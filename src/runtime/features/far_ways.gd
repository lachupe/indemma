class_name FarWays
extends Node3D


const ExitLinesScript = preload("res://src/runtime/world/exit_lines.gd")

const COLOUR := Color(0.8, 0.78, 0.62)
const PIXELS: float = 13.0
const OVER_WAY: float = 1.15
const OVER_DOOR: float = 2.6
const DOORWAY := Vector3(2.7, 2.6, 1.6)
const PASSAGE_STEPS: int = 6
const PASSAGE_WIDTH: float = 2.2
const PASSAGE_FROM: float = 3.6
const PASSAGE_TO: float = 0.9
const PASSAGE_RISE: float = 1.5
const PASSAGE_TUCK: float = 0.05
const PASSAGE_SUNK: float = 0.4
const TREAD_TOP: float = 0.06
const TREAD_JOINT: float = 0.05
const TREAD_SHADE: float = 0.5
const STEP_STONE := Color(0.47, 0.46, 0.43)
const STEP_DARK := Color(0.08, 0.09, 0.09)
const SETTINGS: String = "user://exit-lines.cfg"
const SECTION: String = "exit_lines"
const KEY: String = "inside_places"
const MENU_LABEL: String = "Exit lines inside places"
const MENU_HINT: String = "Inside a cave or a city, draw the exit lines too. Unticked, a way there is its stair or doorway, and says where it leads under the mouse."

var contexts: Contexts = null

var ways: Array[Dictionary] = []
var lines_inside: bool = false
var persist: bool = true

var _boxes: Dictionary[Vector3, BoxMesh] = {}
var _laid: Dictionary[String, ArrayMesh] = {}
var _window: MapWindow = null
var _version: int = -1
var _current: String = ""
var _discovered: int = -1
var _views: int = -1
var _desired: Array[String] = []
var rooms_read: int = 0
var _jumps: Dictionary[String, Array] = {}
var _jumps_of: Array = []
var _kept: Dictionary[String, Dictionary] = {}
var _remake: bool = false

func _init() -> void:
	name = "FarWays"

func bind_contexts(given: Contexts) -> void:
	contexts = given

func _ready() -> void:
	lines_inside = read_setting(SETTINGS)
	if contexts == null or contexts.ui == null or contexts.ui.hud == null:
		return
	contexts.ui.hud.menu.registry.add_check(&"map.exit_lines_inside", "Minimap/Map", MENU_LABEL, toggle,
		func() -> bool: return lines_inside, 46).when(func() -> bool:
			var window: MapWindow = contexts.map.window()
			return window == null or window.exit_lines.is_shown())


static func read_setting(path: String) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return false
	return bool(file.get_value(SECTION, KEY, false))

func toggle() -> void:
	set_lines_inside(not lines_inside)
	if not persist:
		return
	var file := ConfigFile.new()
	file.load(SETTINGS)
	file.set_value(SECTION, KEY, lines_inside)
	file.save(SETTINGS)

func set_lines_inside(on: bool) -> void:
	lines_inside = on


static func inside(layout: MapLayout, from: String, to: String) -> bool:
	return ExitLinesScript.inside_place(layout, from, to)

static func leaves_storey(layout: MapLayout, from: String, direction: String, to: String) -> bool:
	if not inside(layout, from, to) or layout.storey_of(from) == layout.storey_of(to):
		return false
	var side: int = Grid.SIDES.find(direction)
	return side < 0 or not to in layout.beside(from, side) or not from in layout.beside(to, (side + 2) % 4)

static func stub(layout: MapLayout, from: String, direction: String, to: String) -> bool:
	return leaves_storey(layout, from, direction, to) and ExitLinesScript.jump(layout, from, direction, to)

static func apart(layout: MapLayout, from: String, direction: String, to: String) -> bool:
	return inside(layout, from, to) and not leaves_storey(layout, from, direction, to) and ExitLinesScript.jump(layout, from, direction, to)

static func line(layout: MapLayout, from: String, direction: String, to: String) -> bool:
	return ExitLinesScript.jump(layout, from, direction, to) and not leaves_storey(layout, from, direction, to)

static func stubs_of(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	return ways_of(catalogue, id).filter(func(way: Dictionary) -> bool: return not bool(way["level"]))

static func ways_of(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var layout: MapLayout = catalogue.layout
	if layout.frame_of(id) == MapLayout.WORLD:
		return found
	var exits: Dictionary = catalogue.room_table.exits(id)
	for direction: String in exits:
		if not ExitLinesScript.OPPOSITE.has(direction):
			continue
		var entry: Dictionary = exits[direction]
		var flags: Array = entry.get("flags", [])
		if not "EXIT" in flags or "RANDOM" in flags or "SPECIAL" in flags:
			continue
		for to: String in catalogue.room_table.outgoing(id, direction):
			if to != id and catalogue.room_table.has(to) and inside(layout, id, to) and ExitLinesScript.jump(layout, id, direction, to):
				found.append({"direction": direction, "to": to, "level": not leaves_storey(layout, id, direction, to)})
	return found

static func words(catalogue: MapCatalogue, from: String, direction: String, to: String) -> String:
	if not KnownExits.course_shown(catalogue, from, to, direction):
		return ""
	if BakedRooms.deathtrap(catalogue, to):
		return ""
	var text: String = "%s: %s" % [direction, catalogue.room_table.name_of(to)]
	var storeys: int = catalogue.layout.storey_of(to) - catalogue.layout.storey_of(from)
	if (direction == "up" and storeys < 0) or (direction == "down" and storeys > 0) or storeys == 0:
		return text
	return "%s, %d %s %s" % [text, absi(storeys), "storey" if absi(storeys) == 1 else "storeys", "up" if storeys > 0 else "down"]

static func arrival(catalogue: MapCatalogue, from: String, direction: String, to: String) -> String:
	if not direction in Grid.SIDES:
		return ""
	for side: String in Grid.SIDES:
		if from in catalogue.room_table.leads(to, side):
			return side
	return str(ExitLinesScript.OPPOSITE[direction])

static func way_back(catalogue: MapCatalogue, from: String, way: String, to: String) -> String:
	var back: String = BakedRooms.opposite(way)
	if not way in ["up", "down"] or catalogue == null or not catalogue.room_table.has(to) or from in catalogue.room_table.leads(to, back):
		return back
	for side: String in Grid.SIDES:
		if from in catalogue.room_table.leads(to, side):
			return side
	return back


func _process(_delta: float) -> void:
	FrameBudget.begin(&"far_ways")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	var window: MapWindow = contexts.map.window() if contexts != null else _window
	if window == null or window.catalogue == null or window.catalogue.layout == null:
		return
	follow(window)

func follow(window: MapWindow) -> void:
	if not is_same(window, _window):
		_window = window
		_version = -1
		_remake = true
	window.exit_lines.set_inside_places(lines_inside)
	if stale(window):
		rebuild(window)
	assert_targets(window)

func stale(window: MapWindow) -> bool:
	if window.catalogue.layout.version != _version or window.current != _current \
			or DiscoveryPolicy.of(window.catalogue).map_revision != _discovered or window.views.size() != _views:
		return true
	if is_same(window.desired, _desired):
		return false
	_desired = window.desired
	return true

func rebuild(window: MapWindow) -> void:
	var catalogue: MapCatalogue = window.catalogue
	_version = catalogue.layout.version
	_current = window.current
	_discovered = DiscoveryPolicy.of(catalogue).map_revision
	_views = window.views.size()
	_desired = window.desired
	var wanted: Array = wanted_ways(window)
	var old: Dictionary[String, Dictionary] = {}
	if not _remake:
		old = _kept
	else:
		for way: Dictionary in ways:
			(way["node"] as Node3D).queue_free()
	_remake = false
	_kept = {}
	ways.clear()
	FrameBudget.begin(&"far_ways.nodes")
	for entry: Array in wanted:
		var id: String = entry[0]
		var way: Dictionary = entry[1]
		var direction: String = way["direction"]
		var to: String = way["to"]
		var text: String = entry[2]
		var key: String = "%s|%s|%s" % [id, direction, to]
		if _kept.has(key):
			continue
		var node: Node3D = null
		if old.has(key) and old[key]["reads"] == entry:
			node = old[key]["node"]
			old.erase(key)
		else:
			node = target(window, id, direction, to, text)
		if node == null:
			continue
		_kept[key] = {"reads": entry, "node": node}
		ways.append({"room": id, "direction": direction, "to": to, "text": text, "node": node, "level": bool(way["level"])})
	for stale_way: Dictionary in old.values():
		(stale_way["node"] as Node3D).queue_free()
	place_ways(window)
	FrameBudget.end(&"far_ways.nodes")

func wanted_ways(window: MapWindow) -> Array:
	var wanted: Array = []
	if window.active_frame == MapLayout.WORLD:
		return wanted
	var catalogue: MapCatalogue = window.catalogue
	for id: String in window.views:
		if not catalogue.room_table.has(id) or not catalogue.mapped(id):
			continue
		for way: Dictionary in jumps_of(catalogue, id):
			var direction: String = way["direction"]
			var to: String = way["to"]
			if BakedRooms.maze(catalogue, id) or BakedRooms.maze(catalogue, to):
				continue
			var text: String = words(catalogue, id, direction, to)
			if text.is_empty():
				continue
			var view: MapRoomView = window.views[id]
			var side: int = Grid.SIDES.find(direction)
			var door: Vector3 = SidePieces.opened_door(catalogue, id, side) if side >= 0 else Vector3.ZERO
			var flight: bool = side >= 0 and catalogue.layout.storey_of(to) != catalogue.layout.storey_of(id)
			wanted.append([id, way, text, view, view.wall_kit if view != null else "", built(view), id == window.current,
				catalogue.layout.version, door, BedStair.stands(view, side) if flight else false,
				flight_reads(view, side, door) if flight and built(view) else []])
	return wanted

func jumps_of(catalogue: MapCatalogue, id: String) -> Array:
	var from: Array = [catalogue.layout, catalogue.layout.version]
	if _jumps_of.size() != from.size() or not is_same(_jumps_of[0], from[0]) or _jumps_of[1] != from[1]:
		_jumps_of = from
		_jumps.clear()
	if not _jumps.has(id):
		rooms_read += 1
		_jumps[id] = ways_of(catalogue, id)
	return _jumps[id]

func place_ways(window: MapWindow) -> void:
	for way: Dictionary in ways:
		var id: String = way["room"]
		var direction: String = way["direction"]
		var node: Node3D = way["node"]
		node.global_transform = window.global_transform * (window.placement(id) if direction in Grid.SIDES else window.ground_placement(id))

func target(window: MapWindow, id: String, direction: String, to: String, text: String) -> Node3D:
	var node := Node3D.new()
	node.name = "FarWay_%s_%s" % [id, direction]
	var extent := AABB()
	var label_at := Vector3.ZERO
	var side: int = Grid.SIDES.find(direction)
	if side >= 0:
		var normal: Vector3 = RectIndex.side_normal(side)
		var door: Vector3 = SidePieces.opened_door(window.catalogue, id, side)
		door -= normal * (door.dot(normal) - RoomExits.way_reach(window.catalogue, id, side, door.dot(normal)))
		var along := Vector3(absf(normal.z), 0.0, absf(normal.x))
		extent = AABB(door - along * DOORWAY.x * 0.5, Vector3.ZERO).expand(door - normal * DOORWAY.z + along * DOORWAY.x * 0.5 + Vector3.UP * DOORWAY.y)
		label_at = door - normal * 1.5 + Vector3.UP * OVER_DOOR
		var storeys: int = window.catalogue.layout.storey_of(to) - window.catalogue.layout.storey_of(id)
		var layout := window.catalogue.layout
		var river_drop := storeys < 0 and (LandRead.under_bridge(layout, to) == id or (
				BakedRooms.flag(window.catalogue, id, "bridge") and layout.rect_of(id).intersects(layout.rect_of(to))
				and FrameLandFile.sheet_room(layout, to)))
		var view: MapRoomView = window.views.get(id)
		if storeys != 0 and not river_drop and not BedStair.stands(view, side):
			if built(view):
				build_flight(node, view, side, door, storeys > 0)
			else:
				build_passage(node, door, normal, along, storeys > 0)
	else:
		var anchor: Dictionary = window.places(id).get("exit:" + direction, {})
		if anchor.is_empty():
			node.free()
			return null
		var rect: Rect2 = WayShape.stairwell_rect(direction, anchor)
		var floor_y: float = WayShape.foot_of(anchor)
		var target_height: float = WayShape.reach_of(anchor, direction) if WayShape.drawn_room_end(anchor) else Grid.LEVEL_HEIGHT
		var bottom: float = floor_y if direction == "up" else floor_y - target_height
		var top: float = floor_y + target_height if direction == "up" else floor_y + 1.0
		extent = AABB(Vector3(rect.position.x, bottom, rect.position.y), Vector3(rect.size.x, top - bottom, rect.size.y))
		var mouth: Vector3 = WayShape.point(anchor)
		if anchor.has("way"):
			mouth = WayShape.walk_in_room(direction, anchor, WayShape.mouth(anchor))
		label_at = mouth + Vector3.UP * OVER_WAY
	node.set_meta("extent", extent)
	node.set_meta("tooltip", text)
	node.set_meta("way", direction)
	add_child(node)
	node.global_transform = window.global_transform * (window.placement(id) if side >= 0 else window.ground_placement(id))
	if id == window.current:
		var label := SteadyLabel.make(text.substr(text.find(": ") + 2), label_at, COLOUR, PIXELS)
		label.name = "Words"
		DrawReach.camera_end(label, 65.0)
		node.add_child(label)
	return node

func build_passage(node: Node3D, door: Vector3, normal: Vector3, along: Vector3, rising: bool) -> void:
	var flight := Node3D.new()
	flight.name = "Passage"
	flight.set_meta("rising", rising)
	node.add_child(flight)
	for step: int in range(PASSAGE_STEPS):
		var share: float = float(step + 1) / PASSAGE_STEPS
		var inward: float = PASSAGE_FROM - (PASSAGE_FROM - PASSAGE_TO) * (float(step) + 0.5) / PASSAGE_STEPS
		var height: float = PASSAGE_RISE * share if rising else 0.04
		var tread := MeshInstance3D.new()
		var depth: float = (PASSAGE_FROM - PASSAGE_TO) / PASSAGE_STEPS
		var size: Vector3 = along * PASSAGE_WIDTH + Vector3.UP * height + Vector3(absf(normal.x), 0.0, absf(normal.z)) * (depth if rising else depth * 0.8)
		if not _boxes.has(size):
			var box := ShapeLibrary.make_box(size)
			_boxes[size] = box
		tread.mesh = _boxes[size]
		tread.position = door - normal * inward + Vector3.UP * (height * 0.5 + (0.0 if rising else 0.02))
		tread.material_override = MaterialLibrary.standard(STEP_STONE if rising else STEP_STONE.lerp(STEP_DARK, share), 1.0)
		if rising:
			DrawReach.cast(tread)
		else:
			DrawReach.none(tread)
		flight.add_child(tread)

static func built(view: MapRoomView) -> bool:
	return view != null and WayShape.finish(view.hewn, view.masonry, view.in_rock(), view.natural_rock()) == WayShape.FINISHED

static func opening(view: MapRoomView, side: int, door: Vector3) -> Vector2:
	var at: float = -door.dot(Vector3.UP.cross(RectIndex.side_normal(side)))
	var found := Vector2(at - PASSAGE_WIDTH * 0.5, at + PASSAGE_WIDTH * 0.5)
	var nearest: float = INF
	for span: Dictionary in TypedRead.arr(RoomBuild.side(view, side), "stretches"):
		if not TypedRead.text(span, "kind") in ["gate", "gap"]:
			continue
		var run := Vector2(TypedRead.num(span, "from"), TypedRead.num(span, "to"))
		var off: float = absf((run.x + run.y) * 0.5 - at)
		if off < nearest:
			nearest = off
			found = run
	return found

static func flight_frame(side: int, door: Vector3, hole: Vector2) -> Transform3D:
	var normal: Vector3 = RectIndex.side_normal(side)
	var across: Vector3 = Vector3.UP.cross(normal)
	return Transform3D(Basis(across, Vector3.UP, normal), normal * door.dot(normal) - across * (hole.x + hole.y) * 0.5)

static func flight_reads(view: MapRoomView, side: int, door: Vector3) -> Array:
	var hole: Vector2 = opening(view, side, door)
	var at: Transform3D = flight_frame(side, door, hole)
	var wide: float = hole.y - hole.x + PASSAGE_TUCK * 2.0
	var tread: float = PASSAGE_FROM / PASSAGE_STEPS
	var reads: Array = [hole]
	for index: int in range(PASSAGE_STEPS):
		reads.append(floor_span(at, view, wide, -PASSAGE_FROM + tread * index, -PASSAGE_FROM + tread * (index + 1)))
	reads.append(floor_span(at, view, wide, -PASSAGE_FROM, -PASSAGE_FROM))
	reads.append(floor_span(at, view, wide, -PASSAGE_FROM, 0.0))
	return reads

func build_flight(node: Node3D, view: MapRoomView, side: int, door: Vector3, rising: bool) -> void:
	var hole: Vector2 = opening(view, side, door)
	var wide: float = hole.y - hole.x + PASSAGE_TUCK * 2.0
	var flight := Node3D.new()
	flight.name = "Passage"
	flight.set_meta("rising", rising)
	flight.transform = flight_frame(side, door, hole)
	node.add_child(flight)
	if rising:
		lay_rising(flight, view, side, wide)
	else:
		lay_falling(flight, view, wide)
	var waits: PackedStringArray = KitLoad.paths_of(KitStair.step_of(view.stair_kit()))
	if not waits.is_empty():
		KitLoad.when_in(waits, draw_again)

func draw_again() -> void:
	_version = -1
	_remake = true

func lay_rising(flight: Node3D, view: MapRoomView, side: int, wide: float) -> void:
	var size := Vector2(wide, PASSAGE_FROM - PASSAGE_TO)
	var foot: float = floor_span(flight.transform, view, wide, -PASSAGE_FROM, -PASSAGE_FROM).y
	var sunk: float = foot - floor_span(flight.transform, view, wide, -PASSAGE_FROM, 0.0).x + PASSAGE_SUNK
	var of_kit: bool = KitStair.draws(view.stair_kit(), "stairs", "stone", WayShape.FINISHED, PASSAGE_RISE, size, true)
	var step: Mesh = KitStair.step_of(view.stair_kit())
	var count: int = KitStair.steps(PASSAGE_RISE, size.y)
	var courses: int = ceili(sunk / (PASSAGE_RISE / count))
	var body: String = "body|%s|%.3f|%d" % [of_kit, wide, courses]
	var solid: ArrayMesh = ModelMeshes.keep(_laid, body, func() -> ArrayMesh:
		return KitStair.solid_flight(KitStair.step_of(view.stair_kit()), PASSAGE_RISE, size, PASSAGE_TO, courses, of_kit))
	add_part(flight, "Body", solid, Vector3(0.0, foot, -PASSAGE_FROM), Palette.as_colour(step, 0, KitStair.stone_of(view)))
	if not of_kit:
		return
	var broken: bool = KitStair.broken_at(view.id, Grid.SIDES[side])
	var key: String = "%s|%.3f|%s" % [view.stair_kit(), wide, broken]
	var laid: ArrayMesh = ModelMeshes.keep(_laid, key, func() -> ArrayMesh: return KitStair.laid(view.stair_kit(), true, PASSAGE_RISE, size, false, false, broken))
	add_part(flight, "StairParts", laid, Vector3(0.0, foot, -(PASSAGE_FROM + PASSAGE_TO) * 0.5), view.kit_material(step))

func lay_falling(flight: Node3D, view: MapRoomView, wide: float) -> void:
	var step: Mesh = KitStair.step_of(view.stair_kit())
	var stone: Color = KitStair.stone_of(view)
	var tread: float = PASSAGE_FROM / PASSAGE_STEPS
	for index: int in range(PASSAGE_STEPS):
		var from: float = -PASSAGE_FROM + tread * index
		var level: Vector2 = floor_span(flight.transform, view, wide, from, from + tread)
		var colour: Color = stone.lerp(STEP_DARK, TREAD_SHADE * index / (PASSAGE_STEPS - 1.0))
		var bed := AABB(Vector3(-wide * 0.5, level.x - PASSAGE_SUNK, from - TREAD_JOINT), Vector3(wide, level.y - level.x + PASSAGE_SUNK + TREAD_TOP * 0.5, tread + TREAD_JOINT))
		var slab := AABB(Vector3(-wide * 0.5, level.y - TREAD_TOP, from), Vector3(wide, TREAD_TOP * 2.0, tread - TREAD_JOINT))
		DrawReach.none(add_part(flight, "Bed", block(view.stair_kit(), bed.size), bed.get_center(), Palette.as_colour(step, 0, colour.lerp(STEP_DARK, TREAD_SHADE))))
		DrawReach.none(add_part(flight, "Tread", block(view.stair_kit(), slab.size), slab.get_center(), Palette.as_colour(step, 0, colour)))

func block(kit: String, size: Vector3) -> ArrayMesh:
	var held: Vector3 = size.snappedf(0.01)
	return ModelMeshes.keep(_laid, "block|%s|%s" % [kit, held], func() -> ArrayMesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		KitStair.lay_block(tool, KitStair.step_of(kit), AABB(-held * 0.5, held))
		return GpuReadback.made(tool))

func add_part(flight: Node3D, part_name: String, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.position = at
	part.material_override = material
	DrawReach.cast(part)
	flight.add_child(part)
	return part

static func floor_span(at: Transform3D, view: MapRoomView, wide: float, from: float, to: float) -> Vector2:
	var found := Vector2(INF, -INF)
	for along: float in [from, (from + to) * 0.5, to]:
		for aside: float in [-wide * 0.5, 0.0, wide * 0.5]:
			var height: float = DrawnGround.in_room(view, at * Vector3(aside, 0.0, along))
			if is_finite(height):
				found = Vector2(minf(found.x, height), maxf(found.y, height))
	return found if is_finite(found.x) else Vector2.ZERO

func assert_targets(window: MapWindow) -> void:
	var wanted: Array[Node3D] = []
	for extra: Node3D in window.extra_tooltip_targets:
		if is_instance_valid(extra) and not extra.is_queued_for_deletion() and not extra.has_meta("way"):
			wanted.append(extra)
	for way: Dictionary in ways:
		wanted.append(way["node"])
	if wanted != window.extra_tooltip_targets:
		window.extra_tooltip_targets = wanted
