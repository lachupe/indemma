class_name FarWays
extends Node3D

# A stair or a doorway, no line: the ways inside a place (a cave, a city: an instance, never the world).
#
# A local space drawn apart keeps the depth its floors really have: Moria's gates' floor and its top floor are 14
# storeys apart, and a single stair joins them. The window draws one storey of an instance, so the line ExitLines
# drew for such a way was a short arrow out of the stairwell towards a floor that is not there to be seen. The user,
# 2026-10-02, on a way up or down that leads several floors away inside one cave or city: "A stair, no line: draw the
# stair or shaft going up or down out of the room and stop there: no line across the map to the far floor. Taking it
# moves you to that floor as today." And on the level exits that still drew a line (two passages crossing on one
# floor, rooms that do not touch): "I think this should be a setting. I am not sure about this. lines might be very
# helpful. Add a setting and activate you recommended mode per default".
#
# So, inside a place (not the world, where a line still says a room was drawn out of its place), with the setting
# Map > "Exit lines inside places" off, as it is unless ticked:
#
#   * No exit draws a line (ExitLines.jumps_of(), by ExitLines.inside_places, which this feature keeps).
#   * A way to another storey (stub()): a way up or down already stands in the room as its stair, ladder, shaft or
#     hole, a storey tall and ending in the ceiling or the floor (RoomWays), with its arrow over it. A way along the
#     ground that climbs to another floor keeps the doorway its side has, with a short flight of steps at it.
#   * A level way whose two rooms do not touch (apart()): the doorway its side has, and nothing more.
#   * What each leads to is said in words: under the mouse (PropTooltip, through the window's extra targets) for
#     every such way of the rooms drawn, and as a small label over the way in the room the body stands in, which the
#     character's eyes see too: "up: The Seventh Level, 9 storeys up", "west: A Long Corridor".
#   * Taking it: a way up or down is walked out of at the far end (Walker.come_out_of_way()), a passage or a level
#     way between rooms apart is walked in by the far room's door (Walker.walk_into()), and the window swaps the
#     storey it draws.
#
# With the setting ticked every line is drawn inside places as before 2026-10-02, between floors too; the stairs and
# doorways keep their words and the walk is the same. The setting is this feature's (lines_inside), kept in
# user://exit-lines.cfg, read at the start and applied the moment it is toggled.
#
# The words keep what Discovery mode keeps: nothing is named that the character has not entered, nor through a secret
# door it has not found; a deathtrap is never named (its mark says death); a maze's ways say nothing.

const ExitLinesScript = preload("res://src/runtime/world/exit_lines.gd")

## The words' colour: the arrow's over a way up or down (MapRoomView.build_vertical_exit()).
const COLOUR := Color(0.8, 0.78, 0.62)
## How tall the words stand on the screen, in pixels, and how far over the way's mouth or the doorway's floor.
const PIXELS: float = 13.0
const OVER_WAY: float = 1.15
const OVER_DOOR: float = 2.6
## The doorway a climbing passage leaves by, as the mouse finds it: across the side, into the room, and up.
const DOORWAY := Vector3(2.7, 2.6, 1.6)
## A passage's flight: its steps, how wide it is, where it starts and ends in from the side (the wall's own depth is
## up to RoomWays.WALL_KIT), how high it rises to the doorway, and its stone, lit and in the dark of a way down.
const PASSAGE_STEPS: int = 6
const PASSAGE_WIDTH: float = 2.2
const PASSAGE_FROM: float = 3.6
const PASSAGE_TO: float = 0.9
const PASSAGE_RISE: float = 1.5
const STEP_STONE := Color(0.47, 0.46, 0.43)
const STEP_DARK := Color(0.08, 0.09, 0.09)
## Where the setting is kept, beside the game's other settings in user://, and what it is called there.
const SETTINGS: String = "user://exit-lines.cfg"
const SECTION: String = "exit_lines"
const KEY: String = "inside_places"
## The menu's row and the line that explains it (the README's words; the menu's rows have no hint of their own yet).
const MENU_LABEL: String = "Exit lines inside places"
const MENU_HINT: String = "Inside a cave or a city, draw the exit lines too. Unticked, a way there is its stair or doorway, and says where it leads under the mouse."

var contexts: Contexts = null

## What was built last, one record per way: {"room", "direction", "to", "text", "node"}. The node carries the
## tooltip's extent and words; in the body's room it has the label as its child.
var ways: Array[Dictionary] = []
## The setting: whether the exits inside a place draw their lines too. Off unless the player ticked it.
var lines_inside: bool = false
## Whether toggle() writes the setting down. A test that presses the menu's row says no.
var persist: bool = true

## The treads' meshes, by size: a dozen for every passage there is.
var _boxes: Dictionary[Vector3, BoxMesh] = {}
var _window: MapWindow = null
var _version: int = -1
var _current: String = ""
var _discovered: int = -1
var _views: int = -1
var _desired: Array[String] = []

func _init() -> void:
	name = "FarWays"

func bind_contexts(given: Contexts) -> void:
	contexts = given

func _ready() -> void:
	lines_inside = read_setting(SETTINGS)
	if contexts == null or contexts.ui == null or contexts.ui.hud == null:
		return
	# In the minimap's right-click menu (FEAT.59), with what of the map is shown, under Discovery mode's rows (40, 45).
	# Greyed while Settings › Interface › Exit lines hides every line.
	contexts.ui.hud.menu.registry.add_check(&"map.exit_lines_inside", "Minimap/Map", MENU_LABEL, toggle,
		func() -> bool: return lines_inside, 46).when(func() -> bool:
			var window: MapWindow = contexts.map.window()
			return window == null or window.exit_lines.is_shown())

# --- The setting -----------------------------------------------------------------------------------

## What the settings file says, false (no lines inside places) where there is none.
static func read_setting(path: String) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return false
	return bool(file.get_value(SECTION, KEY, false))

## The menu's action: the other value, kept for the next run.
func toggle() -> void:
	set_lines_inside(not lines_inside)
	if not persist:
		return
	var file := ConfigFile.new()
	file.load(SETTINGS)
	file.set_value(SECTION, KEY, lines_inside)
	file.save(SETTINGS)

## Sets the value for this run without writing it (tests and tools); the lines follow in the next frame.
func set_lines_inside(on: bool) -> void:
	lines_inside = on

# --- The rule ------------------------------------------------------------------------------------

## Whether two rooms stand inside one place: one frame, and not the world's.
static func inside(layout: MapLayout, from: String, to: String) -> bool:
	return ExitLinesScript.inside_place(layout, from, to)

## Whether two rooms stand on two storeys of one instance: the window draws one of them.
static func leaves_storey(layout: MapLayout, from: String, to: String) -> bool:
	return inside(layout, from, to) and layout.storey_of(from) != layout.storey_of(to)

## Whether a way is one the room shows as a stair, a shaft or a doorway and no line: it leads to another storey of
## its instance, and not to the room the window would show it leading to anyway (ExitLines.jump()).
static func stub(layout: MapLayout, from: String, direction: String, to: String) -> bool:
	return leaves_storey(layout, from, to) and ExitLinesScript.jump(layout, from, direction, to)

## Whether a way is a level one inside a place whose two rooms do not touch: a doorway (or the room's own way up or
## down) and its words, and a line only with the setting ticked.
static func apart(layout: MapLayout, from: String, direction: String, to: String) -> bool:
	return inside(layout, from, to) and not leaves_storey(layout, from, to) and ExitLinesScript.jump(layout, from, direction, to)

## Whether a way's two rooms do not touch and the way is no stub: in the world the line the game draws; inside a
## place apart(), which a placer counts as the rooms it did not bring together, and which is drawn as a line only with
## the setting ticked.
static func line(layout: MapLayout, from: String, direction: String, to: String) -> bool:
	return ExitLinesScript.jump(layout, from, direction, to) and not leaves_storey(layout, from, to)

## A room's ways that are stubs, each {"direction", "to", "level": false}.
static func stubs_of(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	return ways_of(catalogue, id).filter(func(way: Dictionary) -> bool: return not bool(way["level"]))

## A room's ways inside its place whose rooms do not touch, each {"direction", "to", "level"}: the stubs, and with
## "level" the ways along one storey (apart()). As ExitLines.jumps_of() lists the ways that want a line: never a
## RANDOM or SPECIAL exit nor one that loops back.
static func ways_of(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var layout: MapLayout = catalogue.layout
	if layout.frame_of(id) == MapLayout.WORLD:
		return found
	var exits: Dictionary = catalogue.rooms[id]["exits"]
	for direction: String in exits:
		if not ExitLinesScript.OPPOSITE.has(direction):
			continue
		var entry: Dictionary = exits[direction]
		var flags: Array = entry.get("flags", [])
		if not "EXIT" in flags or "RANDOM" in flags or "SPECIAL" in flags:
			continue
		for to: String in entry.get("outgoing", []):
			if to != id and catalogue.rooms.has(to) and inside(layout, id, to) and ExitLinesScript.jump(layout, id, direction, to):
				found.append({"direction": direction, "to": to, "level": not leaves_storey(layout, id, to)})
	return found

## What a way says of where it leads: "up: The Seventh Level, 9 storeys up", and "west: A Long Corridor" for a level
## one. The count is the storeys between the two floors and its word their order, whatever the exit is called; where
## the two disagree (a way "up" to a room the layout stands lower) the count is left out. "" where nothing may be said: Discovery mode on and the far room not
## entered, or the way through a secret door not found; a deathtrap, which its own mark names.
static func words(catalogue: MapCatalogue, from: String, direction: String, to: String) -> String:
	var policy: DiscoveryPolicy = catalogue.discovery
	if policy.enabled and (not policy.visited.has(from) or not policy.visited.has(to) or policy.secret_unknown(catalogue, from, direction)):
		return ""
	if MapPresentation.is_deathtrap(catalogue, to):
		return ""
	var text: String = "%s: %s" % [direction, str(catalogue.rooms[to].get("name", "?"))]
	var storeys: int = catalogue.layout.storey_of(to) - catalogue.layout.storey_of(from)
	if (direction == "up" and storeys < 0) or (direction == "down" and storeys > 0) or storeys == 0:
		return text
	return "%s, %d %s %s" % [text, absi(storeys), "storey" if absi(storeys) == 1 else "storeys", "up" if storeys > 0 else "down"]

## The side of `to` a body coming by the stub `direction` from `from` walks in by: the side of its way back, else
## the side opposite. "" for a way up or down.
static func arrival(catalogue: MapCatalogue, from: String, direction: String, to: String) -> String:
	if not direction in Grid.SIDES:
		return ""
	for side: String in Grid.SIDES:
		if from in ExitRule.of_room(catalogue.rooms, to, side):
			return side
	return str(ExitLinesScript.OPPOSITE[direction])

## The way of `to` a body come from `from` by `way` comes in by: the way back where it leads to `from`, else, for a way up or down,
## the side of `to` that leads back (MAPEDIT.924: 4732's way down comes out in 17756 by its north side, whose way up leads to
## 4733, so the body climbed out of the wrong way, at the far side of the room).
static func way_back(catalogue: MapCatalogue, from: String, way: String, to: String) -> String:
	var back: String = MapPresentation.opposite(way)
	if not way in ["up", "down"] or catalogue == null or not catalogue.rooms.has(to) or from in ExitRule.of_room(catalogue.rooms, to, back):
		return back
	for side: String in Grid.SIDES:
		if from in ExitRule.of_room(catalogue.rooms, to, side):
			return side
	return back

# --- The feature: the setting to the lines, the words in ------------------------------------------

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"far_ways")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	var window: MapWindow = contexts.map.window() if contexts != null else _window
	if window == null or window.catalogue == null or window.catalogue.layout == null:
		return
	follow(window)

## Brings the lines and the words up to the window: called every frame, and by tests with a window of their own.
func follow(window: MapWindow) -> void:
	if not is_same(window, _window):
		_window = window
		_version = -1
	window.exit_lines.set_inside_places(lines_inside)
	if stale(window):
		rebuild(window)
	assert_targets(window)

## Whether the words were made for another window than this one: another layout, the body in another room, more
## found out, or other rooms built.
func stale(window: MapWindow) -> bool:
	if window.catalogue.layout.version != _version or window.current != _current \
			or window.catalogue.discovery.map_revision != _discovered or window.views.size() != _views:
		return true
	if is_same(window.desired, _desired):
		return false
	_desired = window.desired
	return true

func rebuild(window: MapWindow) -> void:
	var catalogue: MapCatalogue = window.catalogue
	_version = catalogue.layout.version
	_current = window.current
	_discovered = catalogue.discovery.map_revision
	_views = window.views.size()
	_desired = window.desired
	for way: Dictionary in ways:
		(way["node"] as Node3D).queue_free()
	ways.clear()
	if window.active_frame == MapLayout.WORLD:
		return
	var mazes: MazeRule = catalogue.maze
	for id: String in window.views:
		if not catalogue.rooms.has(id) or not catalogue.mapped(id):
			continue
		for way: Dictionary in ways_of(catalogue, id):
			var direction: String = way["direction"]
			var to: String = way["to"]
			# A maze's exits out of order are the maze (MazeRule, the map's own).
			if mazes.is_maze(id) or mazes.is_maze(to):
				continue
			var text: String = words(catalogue, id, direction, to)
			if text.is_empty():
				continue
			var node: Node3D = target(window, id, direction, to, text)
			if node == null:
				continue
			ways.append({"room": id, "direction": direction, "to": to, "text": text, "node": node, "level": bool(way["level"])})

## The node the mouse finds a way by, where the way stands: the stairwell's box for a way up or down, the doorway for
## a passage. In the body's room it carries the words as a label too. Null where the room's layout has no such way.
func target(window: MapWindow, id: String, direction: String, to: String, text: String) -> Node3D:
	var node := Node3D.new()
	node.name = "FarWay_%s_%s" % [id, direction]
	var extent := AABB()
	var label_at := Vector3.ZERO
	var side: int = Grid.SIDES.find(direction)
	if side >= 0:
		var normal: Vector3 = RectIndex.side_normal(side)
		var door: Vector3 = RectIndex.door_local(window.catalogue.layout, id, side)
		var along := Vector3(absf(normal.z), 0.0, absf(normal.x))
		extent = AABB(door - along * DOORWAY.x * 0.5, Vector3.ZERO).expand(door - normal * DOORWAY.z + along * DOORWAY.x * 0.5 + Vector3.UP * DOORWAY.y)
		label_at = door - normal * 1.5 + Vector3.UP * OVER_DOOR
		# A passage to another storey has its flight; a level way to a room apart is the doorway alone.
		var storeys: int = window.catalogue.layout.storey_of(to) - window.catalogue.layout.storey_of(id)
		if storeys != 0:
			build_passage(node, door, normal, along, storeys > 0)
	else:
		var anchor: Dictionary = window.places(id).get("exit:" + direction, {})
		if anchor.is_empty():
			node.free()
			return null
		var rect: Rect2 = RoomLayout.stairwell_rect(direction, anchor)
		var floor_y: float = RoomLayout.point(anchor).y
		var reach: float = RoomWays.reach_of(anchor, direction) if anchor.has("border") or anchor.has("reach") else Grid.LEVEL_HEIGHT
		var bottom: float = floor_y if direction == "up" else floor_y - reach
		var top: float = floor_y + reach if direction == "up" else floor_y + 1.0
		extent = AABB(Vector3(rect.position.x, bottom, rect.position.y), Vector3(rect.size.x, top - bottom, rect.size.y))
		var mouth: Vector3 = RoomLayout.point(anchor)
		if anchor.has("way"):
			mouth = RoomWays.in_room(direction, anchor, RoomWays.mouth(anchor))
		label_at = mouth + Vector3.UP * OVER_WAY
	node.set_meta("extent", extent)
	node.set_meta("tooltip", text)
	node.set_meta("way", direction)
	add_child(node)
	# A way up or down stands on the room's ground, at the land's scale in a mild miniature (MapWindow.ground_placement()).
	node.global_transform = window.global_transform * (window.placement(id) if side >= 0 else window.ground_placement(id))
	if id == window.current:
		var label := SteadyLabel.make(text.substr(text.find(": ") + 2), label_at, COLOUR, PIXELS)
		label.name = "Words"
		label.visibility_range_end = 65.0
		node.add_child(label)
	return node

## What stands at the doorway of a passage that climbs to another storey, so that the way reads as a stair and not as
## a door into the next room: going up, a short flight of stone steps rising to the doorway; going down, the same
## flight drawn dark on the floor, its treads growing darker towards the doorway -- the floor is the room's own
## (MapRoomView) and is not cut from here, so a way down is a mark, as a stair down is on a plan.
func build_passage(node: Node3D, door: Vector3, normal: Vector3, along: Vector3, rising: bool) -> void:
	var flight := Node3D.new()
	flight.name = "Passage"
	flight.set_meta("rising", rising)
	node.add_child(flight)
	for step: int in range(PASSAGE_STEPS):
		# From the room's floor (step 0, furthest in) to the doorway.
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
		tread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if rising else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flight.add_child(tread)

## Keeps the ways among the window's tooltip targets: whoever owns that list assigns it whole (the explorer, the
## startup watch), so they are put back whenever they are missing, and the ones freed are taken out.
func assert_targets(window: MapWindow) -> void:
	var wanted: Array[Node3D] = []
	for extra: Node3D in window.extra_tooltip_targets:
		if is_instance_valid(extra) and not extra.is_queued_for_deletion() and not extra.has_meta("way"):
			wanted.append(extra)
	for way: Dictionary in ways:
		wanted.append(way["node"])
	if wanted != window.extra_tooltip_targets:
		window.extra_tooltip_targets = wanted
