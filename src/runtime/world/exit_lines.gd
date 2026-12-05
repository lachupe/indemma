extends WindowHook

# The lines MMapper draws for exits that jump across the map, for the rooms the window holds.
#
# MMapper's grid has one room to a cell, so a mapper who found the cell a room stands in taken drew
# the room somewhere else and tied it back with a longer exit. A step east can then land four cells
# on, on another level, or across the map, and nothing on the map says where it went. Local spaces
# (docs/current/map-layout.md, "Frames and local spaces") put the displaced places back where they stand, and raised rooms and
# subzones will put back more; until they do, a line says where such an exit leads, as MMapper's
# connections do:
#
#   * It leaves by the middle of the side the exit is on, out through the doorway a short stub, and
#     goes on to the matching side of the room it leads to, the side opposite, which is where MMapper
#     puts it. A way up or down that leads far from straight over or under starts at its stairwell.
#   * Where the room it leads to is outside the window, it goes a short way towards that room and
#     ends in a small arrowhead, fading out.
#   * A way both ways -- the room it leads to has the opposite way back -- is one line. A way with none
#     back, and a fall, carries a small arrowhead into the room it leads to.
#   * A long line keeps its ends and fades in its middle, as MMapper's do, so that a few long lines
#     across the window do not cover what lies under them.
#   * Nothing is drawn for a step the window already shows (the room across that side, in the same
#     frame), for a crossing into or out of a local space, which has its door and its zoom, for a
#     RANDOM or SPECIAL exit, or for a room of a maze, where exits out of order are the maze.
#   * Nothing is drawn inside a place either (a cave, a city: a local space drawn apart), unless Map >
#     "Exit lines inside places" is ticked (inside_places; the user, 2026-10-02: no long arrow lines
#     inside a cave or a city, and a setting for those who find them helpful). There a way is the
#     room's own stair, shaft or doorway, and FarWays says in words where it leads. The world's lines
#     are the same either way.
#
# Both ends stand where the layout draws their rooms, through the window's placement, so a raised
# room or a stacked storey is followed. A line lies just above the ground, and wherever it passes
# over the room the body stands in it keeps to that room's floor, never at head height.
#
# It is cheap: one mesh for the whole window, built again only when the window's rooms change,
# unshaded, and a constant few pixels wide at any zoom. Where a tree or a wall stands in front of it,
# it shows through faintly rather than breaking off. It fades out as the map camera pulls far back
# and in the character's eyes, it says nothing in words, and it has no tooltip. The Map menu's
# "Exit lines" hides it.
#
# The minimap is not given lines: it stays a plain view of MMapper's grid.
#
# No class_name: MapWindow preloads it.

## The colour of a line is the palette's token map_exit_line (a dusty ochre, muted, and no colour the map already uses
## for something else), the same one the minimap draws its exit lines in (FEAT.501): one token, read by both.
## Along each side it has a thin edge of a dark earth, half seen through, as a line on a printed map
## has: ochre alone is as light as the olive of Lorien's grass and Fornost's paving, and vanished there.
const COLOUR_TOKEN := &"map_exit_line"
const EDGE_COLOUR := Color(0.16, 0.13, 0.09, 0.5)

## How much of a line shows where nothing stands in front of it, and how much through what does.
const OPACITY: float = 0.85
const THROUGH: float = 0.3
## A line's ochre core and the dark edge along either side of it, and an arrowhead's length and width,
## in pixels of a window 1,080 high. A taller window draws them larger in proportion, so that they look
## as thin on any screen.
const CORE: float = 2.0
const EDGE: float = 1.0
const ARROW_LENGTH: float = 11.0
const ARROW_WIDTH: float = 8.0
## How far above the ground a line lies: clear of the floor's own grain, below anything that stands.
const LIFT: float = 0.18
## How far a line leaves a room's side, through its doorway, before it turns towards its other end.
const STUB: float = 2.5
## How far a line goes towards a room outside the window, and how much of it is left at its arrowhead.
const FAR_REACH: float = 11.0
const FAR_FADE: float = 0.45
## A line of LONG_LINE or more keeps its ends at full strength for LONG_END, and eases over LONG_EASE
## to FAINT in the middle, as MMapper's long connections do. Four rooms: shorter, there is no middle
## left to fade.
const LONG_LINE: float = 64.0
const LONG_END: float = 20.0
const LONG_EASE: float = 8.0
const FAINT: float = 0.4
## The map camera's sizes between which the lines fade out as it pulls back. Out to the nearby view
## the window's rooms fill the screen; past it they are a patch in the middle of a map, and lines only
## in that patch would say something false about the rest.
const FADE_NEAR: float = 450.0
const FADE_FAR: float = 900.0
## How quickly the lines fade out going into the character's eyes, and in again coming out.
const FADE_RATE: float = 8.0
## How long a frame may spend, in microseconds, working out the ways of rooms the lines have not met
## before. A window somewhere new holds nearly three hundred of them, which took 5 to 30 ms in one go;
## spread like this the lines follow the window a few frames later, as its rooms do.
const PREPARE_BUDGET: int = 1500
## A way up or down to a room beside it on the same level, at most this many cells aside, is a step
## up onto a raised room, not a jump.
const STEP_REACH: int = 3
## The way out of each side of a room, in Grid.SIDES order, in the room's own frame.
const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
## Each way's way back.
const OPPOSITE: Dictionary = {"west": "east", "east": "west", "north": "south", "south": "north", "up": "down", "down": "up"}

## Whether the lines are drawn at all: the Map menu's "Exit lines". Kept for the session, so that a
## window made for another map keeps the choice.
static var shown: bool = true

## What was drawn when the window last changed, one record per line:
##
##   from, direction, to   the way the line stands for
##   arrival               the side of `to` it ends at, its stairwell ("up", "down"), or "" for its middle
##   two_way               whether `to` has the opposite way back, so that the line stands for both
##   joined                whether it runs to `to`, which the window holds, rather than towards it
##   arrow                 whether it ends in an arrowhead: one way, a fall, or towards a room outside
##   fall                  whether the way is a fall
##   points, alphas        where it runs, in the window, and how much of it shows at each point
var lines: Array[Dictionary] = []
## Whether the exits inside a place (any frame but the world's) draw their lines too: Map > Exit lines
## inside places, which FarWays keeps. Off, a way there is a stair or a doorway with its words.
var inside_places: bool = false
## Whether a way the layout draws as a trodden path (MapLayout.path_of(), PathRules; docs/current/ground-and-ways.md, "Trodden paths") draws no line;
## a steep one (PathRecord.steep) none either, since package P8 draws its climb.
## On since the path rules' switch (2026-10-03), with MapLayout.paths_drawn; off, the lines are as they were before.
var use_paths: bool = true
## How many times the lines were built, and how long the last build took.
var build_count: int = 0
var build_ms: float = 0.0
## How much of the lines shows now, from the camera: 1 in the map at room framing, 0 in the eyes.
var strength: float = 1.0
## The mesh every line of the window is drawn in.
var mesh_instance := MeshInstance3D.new()

var _mesh := ImmediateMesh.new()
## The line colour: the palette's map_exit_line, handed in by the composition root (MapExplorer) at start and at every
## palette change; the world layer reads no palette itself.
var line_colour: Color = Color.WHITE
var _material := ShaderMaterial.new()
var _through := ShaderMaterial.new()
var _applied: float = -1.0
## How many corners the mesh holds.
var _corners: int = 0
## What the lines were last built for: the window's map, overlay and layout version, its frame and
## origin, the room the body is in, and its rooms, compared by content once the list is new.
var _catalogue: MapCatalogue
var _overlay: MapOverlay
var _version: int = -1
var _frame: StringName = &""
var _origin := Vector3i.ZERO
var _current: String = ""
var _desired: Array[String] = []
var _desired_seen: Array[String] = []
## What the profile had discovered when the lines were built (DiscoveryPolicy.map_revision).
var _discovered: int = -1
## Worked out once for the map, the overlay and the layout version: each room's ways that want a line. Whether a
## room is a maze's is the map's own rule's to say and to keep (MapCatalogue.maze, MazeRule).
var _jumps: Dictionary[String, Array] = {}
## Where the stairwells of rooms not yet built stand in them, by "room:direction". A room built has
## its own, which is asked first.
var _wells: Dictionary[String, Vector3] = {}
## Whether the window has changed since the lines were last built, and they wait for its rooms' ways
## to be worked out.
var _waiting: bool = false

static var _shader: Shader
static var _shader_through: Shader

func _init() -> void:
	name = "ExitLines"
	mesh_instance.name = "Lines"
	mesh_instance.mesh = _mesh
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if _shader == null:
		_shader = Shader.new()
		_shader.code = shader_code(false)
		_shader_through = Shader.new()
		_shader_through.code = shader_code(true)
	_material.shader = _shader
	_through.shader = _shader_through
	for material: ShaderMaterial in [_material, _through]:
		material.set_shader_parameter("colour", line_colour)
		material.set_shader_parameter("edge_colour", EDGE_COLOUR)
		material.set_shader_parameter("core_share", CORE / (CORE + EDGE * 2.0))
	_material.next_pass = _through
	mesh_instance.material_override = _material
	add_child(mesh_instance)
	apply_strength()

## Shows or hides the lines, for the Map menu.
## The palette's colour for the lines (COLOUR_TOKEN), now and for every line drawn from here on.
func set_colour(colour: Color) -> void:
	line_colour = colour
	for material: ShaderMaterial in [_material, _through]:
		material.set_shader_parameter("colour", colour)

func toggle() -> void:
	set_shown(not shown)

## The map whose ways jumps_of() reads, for a reader with no window (tools/arrow_census.gd).
func use_map(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	_catalogue = catalogue
	_overlay = overlay

func set_shown(on: bool) -> void:
	shown = on
	if not on:
		strength = 0.0
		apply_strength()

func is_shown() -> bool:
	return shown

## Leaves out the lines of the ways drawn as paths (use_paths), or draws them, and has the lines built again.
func set_use_paths(on: bool) -> void:
	if on == use_paths:
		return
	use_paths = on
	_version = -1

## Draws the lines inside places, or leaves them out, and has the lines built again.
func set_inside_places(on: bool) -> void:
	if on == inside_places:
		return
	inside_places = on
	# As after another layout (adopt()): each room's ways are worked out again, and the lines rebuilt.
	_version = -1

## Whether two rooms stand in one place drawn apart (a cave, a city: a frame of its own), not in the world.
static func inside_place(layout: MapLayout, from: String, to: String) -> bool:
	var frame: StringName = layout.frame_of(from)
	return frame != MapLayout.WORLD and frame == layout.frame_of(to)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"exit_lines")
	process_frame_work(delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	if stale(window):
		_waiting = true
	if _waiting and prepare(window, PREPARE_BUDGET):
		_waiting = false
		rebuild()
	var wanted: float = 0.0
	if shown and window.details_shown and not lines.is_empty():
		wanted = camera_strength(get_viewport().get_camera_3d() if is_inside_tree() else null)
	if absf(wanted - strength) < 0.01:
		strength = wanted
	else:
		strength = lerpf(strength, wanted, 1.0 - exp(-FADE_RATE * delta))
	apply_strength()

## How much of the lines a camera sees: none from the character's eyes; from the map camera all of
## them out to FADE_NEAR, then less, and none past FADE_FAR.
static func camera_strength(camera: Camera3D) -> float:
	if camera == null:
		return 1.0
	if camera.get_parent() is FirstPersonView:
		return 0.0
	return 1.0 - clampf((camera.size - FADE_NEAR) / (FADE_FAR - FADE_NEAR), 0.0, 1.0)

func apply_strength() -> void:
	mesh_instance.visible = strength > 0.01
	if absf(strength - _applied) < 0.004:
		return
	_applied = strength
	_material.set_shader_parameter("strength", OPACITY * strength)
	_through.set_shader_parameter("strength", THROUGH * strength)

## Whether the window has changed since the lines were built: another map, overlay or layout, another
## frame or origin, the body in another room, or other rooms. The rooms are compared by content only
## once the window has made a new list of them, so standing still costs nothing.
func stale(window: MapWindow) -> bool:
	var layout: MapLayout = window.catalogue.layout
	if not is_same(window.catalogue, _catalogue) or not is_same(window.overlay, _overlay):
		return true
	if layout.version != _version or window.active_frame != _frame or window.origin != _origin \
			or window.current != _current or window.catalogue.discovery.map_revision != _discovered:
		return true
	if is_same(window.desired, _desired_seen):
		return false
	_desired_seen = window.desired
	return window.desired != _desired

## Forgets what was worked out for another map, overlay or layout than the window's, and tells the map's maze rule
## the window's overlay (MazeRule.adopt(): LayoutPipeline.commit() told it already but for a window made without it).
func adopt(window: MapWindow) -> void:
	var layout: MapLayout = window.catalogue.layout
	if not is_same(window.catalogue, _catalogue) or not is_same(window.overlay, _overlay) or layout.version != _version:
		_jumps.clear()
		_wells.clear()
	_catalogue = window.catalogue
	_overlay = window.overlay
	_version = layout.version
	_catalogue.maze.adopt(_overlay)

## Works out what the window's rooms need that the lines have not met before, for `budget`
## microseconds at most: each room's ways, and where the stairwells stand that a line starts or ends
## at in a room not yet built, which RoomLayout takes most of a millisecond to place. Whether all of
## it is known now.
func prepare(window: MapWindow, budget: int) -> bool:
	var started: int = Time.get_ticks_usec()
	adopt(window)
	for id: String in window.desired:
		if _jumps.has(id):
			continue
		if Time.get_ticks_usec() - started > budget:
			return false
		jumps_of(id)
	for id: String in window.desired:
		for way: Dictionary in shown_jumps(id):
			var direction: String = way["direction"]
			var to: String = way["to"]
			var wells: Array[Array] = []
			if not direction in Grid.SIDES:
				wells.append([id, direction])
				if window.desired.has(to) and id in ExitRule.of_room(_catalogue.rooms, to, OPPOSITE[direction]):
					wells.append([to, OPPOSITE[direction]])
			for well: Array in wells:
				if window.views.has(well[0]) or _wells.has("%s:%s" % well):
					continue
				if Time.get_ticks_usec() - started > budget:
					return false
				stairwell(window, well[0], well[1])
	return true

## Builds the lines for the window's rooms as the window stands now.
func rebuild() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	var started: int = Time.get_ticks_usec()
	adopt(window)
	_frame = window.active_frame
	_origin = window.origin
	_current = window.current
	_desired_seen = window.desired
	_desired = window.desired.duplicate()
	_discovered = window.catalogue.discovery.map_revision
	lines.clear()
	var inside: Dictionary[String, bool] = {}
	for id: String in window.desired:
		inside[id] = true
	# The room the body stands in, whose floor a line keeps to wherever it passes over it.
	var body := Vector3.INF
	if window.catalogue.rooms.has(window.current):
		body = window.placement(window.current).origin
	var drawn: Dictionary[String, bool] = {}
	for id: String in window.desired:
		for way: Dictionary in shown_jumps(id):
			var direction: String = way["direction"]
			var to: String = way["to"]
			var back: String = OPPOSITE[direction]
			var two_way: bool = not bool(way["fall"]) and plain_way(to, back, id) \
				and not _catalogue.discovery.secret_unknown(_catalogue, to, back)
			if two_way:
				# Drawn once, from whichever end the window holds first.
				var first: bool = int(id) < int(to) or (int(id) == int(to) and id < to)
				var key: String = "%s|%s|%s" % ([id, direction, to] if first else [to, back, id])
				if drawn.has(key):
					continue
				drawn[key] = true
			var line: Dictionary = {"from": id, "direction": direction, "to": to, "two_way": two_way,
				"fall": bool(way["fall"]), "joined": inside.has(to)}
			shape(window, line, body)
			lines.append(line)
	draw()
	build_count += 1
	build_ms = (Time.get_ticks_usec() - started) / 1000.0

## Where one line runs: its points and how much of it shows at each, its arrival and its arrowhead.
## `body` is the middle of the room the body stands in, or INF for none.
func shape(window: MapWindow, line: Dictionary, body: Vector3 = Vector3.INF) -> void:
	var from: String = line["from"]
	var to: String = line["to"]
	var direction: String = line["direction"]
	var back: String = OPPOSITE[direction]
	# A way along the ground arrives by the side opposite; a way up or down by the stairwell of the way
	# back, where there is one, and otherwise somewhere in the room's middle.
	var arrival: String = back
	if not back in Grid.SIDES and not from in ExitRule.of_room(_catalogue.rooms, to, back):
		arrival = ""
	line["arrival"] = arrival
	var start: PackedVector3Array = ends_at(window, from, direction)
	var points := PackedVector3Array([start[0]])
	var alphas := PackedFloat32Array([1.0])
	if start[1] != start[0]:
		points.append(start[1])
		alphas.append(1.0)
	if bool(line["joined"]):
		var finish: PackedVector3Array = ends_at(window, to, arrival)
		var run: Array = fade_long(points, alphas, finish[1])
		points = run[0]
		alphas = run[1]
		if finish[0] != finish[1]:
			points.append(finish[0])
			alphas.append(1.0)
		line["arrow"] = not bool(line["two_way"])
	else:
		# Towards the room outside the window: where it stands is enough to aim at.
		points.append(start[1] + towards(start[1], window.placement(to).origin, direction) * FAR_REACH)
		alphas.append(FAR_FADE)
		line["arrow"] = true
	# Never across the room the body stands in at head height: there it keeps to that room's floor.
	if body != Vector3.INF:
		var kept: Array = keep_low(points, alphas, body, Grid.SIZE * 0.5, body.y + LIFT)
		points = kept[0]
		alphas = kept[1]
	line["points"] = points
	line["alphas"] = alphas

## The two points a line takes at one of its ends, in the window: where it meets the room, and where
## it turns, out through the doorway. At a stairwell, or at the room's middle for "", both are one
## point.
func ends_at(window: MapWindow, id: String, direction: String) -> PackedVector3Array:
	var place: Transform3D = window.placement(id)
	var side: int = Grid.SIDES.find(direction)
	if side >= 0:
		var at: Vector3 = place * (NORMALS[side] * Grid.SIZE * 0.5) + Vector3.UP * LIFT
		var turn: Vector3 = place * (NORMALS[side] * (Grid.SIZE * 0.5 + STUB)) + Vector3.UP * LIFT
		return PackedVector3Array([at, turn])
	# On the room's ground, where its way up or down stands (MapWindow.ground_placement()).
	var well: Vector3 = window.ground_placement(id) * stairwell(window, id, direction) + Vector3.UP * LIFT
	return PackedVector3Array([well, well])

## Where a room's way up or down meets its floor, in the room's frame: the mouth of the way its
## layout places (RoomLayout, RoomWays), or its middle for any other direction.
func stairwell(window: MapWindow, id: String, direction: String) -> Vector3:
	if direction != "up" and direction != "down":
		return Vector3.ZERO
	var key: String = id + ":" + direction
	var anchors: Dictionary = {}
	if window.views.has(id):
		anchors = window.views[id].anchors
	elif _wells.has(key):
		return _wells[key]
	else:
		var wanted: Array[String] = [direction]
		anchors = RoomLayout.resolve(_catalogue, _overlay, id, wanted)
	var anchor: Dictionary = anchors.get("exit:" + direction, {})
	var point := Vector3.ZERO
	if not anchor.is_empty():
		point = RoomWays.in_room(direction, anchor, RoomWays.mouth(anchor)) if anchor.has("way") else RoomLayout.point(anchor)
		point.y = 0.0
		# With the fine grid the way stands on the ground under its footprint (RoomWaysBuilder.sunk()): its end is
		# where it was set down, on the room's floor (SPEC section 2, the exit lines' ends).
		if window.views.has(id) and _catalogue.layout.ground.has_land():
			point.y = float(window.views[id].get_meta(RoomWaysBuilder.WAY_SINK + direction, 0.0))
	if not window.views.has(id):
		_wells[key] = point
	return point

## Which way a line goes from its stub towards a room the window does not hold: towards where that
## room stands, along the ground; straight out of the side it leaves by where that room stands behind
## it, as a room over or under the next cell does; and for a way up or down with nothing aside,
## straight up or down.
static func towards(from: Vector3, to: Vector3, direction: String) -> Vector3:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var side: int = Grid.SIDES.find(direction)
	if side >= 0:
		if flat.length() < 0.5 or flat.normalized().dot(NORMALS[side]) < 0.2:
			return NORMALS[side]
		return flat.normalized()
	if flat.length() >= 0.5:
		return flat.normalized()
	return Vector3.UP if direction == "up" else Vector3.DOWN

## A line with the run from its last point to `to` added, faded in its middle where the run is long.
## Returns [points, alphas].
static func fade_long(points: PackedVector3Array, alphas: PackedFloat32Array, to: Vector3) -> Array:
	var longer: PackedVector3Array = points.duplicate()
	var longer_alphas: PackedFloat32Array = alphas.duplicate()
	var from: Vector3 = points[points.size() - 1]
	var length: float = from.distance_to(to)
	if length >= LONG_LINE:
		for step: Array in [[LONG_END, 1.0], [LONG_END + LONG_EASE, FAINT], [length - LONG_END - LONG_EASE, FAINT],
				[length - LONG_END, 1.0]]:
			longer.append(from.lerp(to, float(step[0]) / length))
			longer_alphas.append(float(step[1]))
	longer.append(to)
	longer_alphas.append(1.0)
	return [longer, longer_alphas]

## A line kept to a room's floor wherever it passes over the room: every point of it within the
## room's square, and the points where it crosses the square's edge, at `floor`; the rest as it was.
## Nothing changes for a line that is already at that height there. Returns [points, alphas].
static func keep_low(points: PackedVector3Array, alphas: PackedFloat32Array, centre: Vector3, half: float,
		floor: float) -> Array:
	var kept := PackedVector3Array()
	var kept_alphas := PackedFloat32Array()
	var moved: bool = false
	for index: int in range(points.size()):
		var point: Vector3 = points[index]
		if index > 0:
			var from: Vector3 = points[index - 1]
			for t: float in edge_crossings(from, point, centre, half):
				var crossing: Vector3 = from.lerp(point, t)
				moved = moved or absf(crossing.y - floor) > 0.01
				crossing.y = floor
				kept.append(crossing)
				kept_alphas.append(lerpf(alphas[index - 1], alphas[index], t))
		if absf(point.x - centre.x) <= half and absf(point.z - centre.z) <= half:
			moved = moved or absf(point.y - floor) > 0.01
			point.y = floor
		kept.append(point)
		kept_alphas.append(alphas[index])
	if not moved:
		return [points, alphas]
	return [kept, kept_alphas]

## Where a run from one point to another crosses the edge of a square round `centre`, seen from above,
## as shares of the run strictly between its ends, in order.
static func edge_crossings(from: Vector3, to: Vector3, centre: Vector3, half: float) -> Array[float]:
	var found: Array[float] = []
	var enter: float = 0.0
	var leave: float = 1.0
	for axis: int in [0, 2]:
		var start: float = from[axis] - centre[axis]
		var span: float = to[axis] - from[axis]
		if absf(span) < 0.000001:
			if absf(start) > half:
				return found
			continue
		var a: float = (-half - start) / span
		var b: float = (half - start) / span
		enter = maxf(enter, minf(a, b))
		leave = minf(leave, maxf(a, b))
	if enter >= leave:
		return found
	if enter > 0.0001:
		found.append(enter)
	if leave < 0.9999:
		found.append(leave)
	return found

## Fills the mesh with every line: a strip of quads along each, widened on screen by the shader, and
## an arrowhead where one ends in one.
func draw() -> void:
	_mesh.clear_surfaces()
	_corners = 0
	var any: bool = false
	for line: Dictionary in lines:
		var points: PackedVector3Array = line["points"]
		for index: int in range(1, points.size()):
			any = any or points[index].distance_to(points[index - 1]) >= 0.001
	if not any:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for line: Dictionary in lines:
		var points: PackedVector3Array = line["points"]
		var alphas: PackedFloat32Array = line["alphas"]
		var last := Vector3.ZERO
		for index: int in range(1, points.size()):
			var run: Vector3 = points[index] - points[index - 1]
			if run.length() < 0.001:
				continue
			last = run.normalized()
			quad(points[index - 1], points[index], last, alphas[index - 1], alphas[index])
		if bool(line.get("arrow", false)) and last != Vector3.ZERO:
			arrowhead(points[points.size() - 1], last, alphas[alphas.size() - 1])
	_mesh.surface_end()

## One run of a line: a quad as wide as the core and its two edges, whose corners carry which side of
## the line they are on, for the shader to tell the core from the edge.
func quad(from: Vector3, to: Vector3, along: Vector3, from_alpha: float, to_alpha: float) -> void:
	var half: float = CORE * 0.5 + EDGE
	for corner: Array in [[from, 1.0, from_alpha], [from, -1.0, from_alpha], [to, 1.0, to_alpha],
			[to, 1.0, to_alpha], [from, -1.0, from_alpha], [to, -1.0, to_alpha]]:
		vertex(corner[0], along, Vector2(0.0, half * float(corner[1])), float(corner[2]), float(corner[1]), true)

## An arrowhead pointing along the line with its tip at `tip`: the edge's dark triangle a little
## larger, then the ochre one over it.
func arrowhead(tip: Vector3, along: Vector3, alpha: float) -> void:
	for grow: float in [EDGE * 1.5, 0.0]:
		var core: bool = grow == 0.0
		vertex(tip, along, Vector2(grow, 0.0), alpha, 0.0, core)
		vertex(tip, along, Vector2(-ARROW_LENGTH - grow, ARROW_WIDTH * 0.5 + grow), alpha, 0.0, core)
		vertex(tip, along, Vector2(-ARROW_LENGTH - grow, -ARROW_WIDTH * 0.5 - grow), alpha, 0.0, core)

## One corner: the point on the line, the way the line runs there, how far the corner stands from the
## point on screen, along the line and across it, in pixels of a window 1,080 high, how much of the line
## shows there, which side of the line it is on (-1 to 1, 0 for an arrowhead), and whether it is ochre
## rather than the edge's dark.
func vertex(point: Vector3, along: Vector3, offset: Vector2, alpha: float, side: float, core: bool) -> void:
	_mesh.surface_set_normal(along)
	_mesh.surface_set_uv(offset)
	_mesh.surface_set_uv2(Vector2(side, 0.0))
	_mesh.surface_set_color(Color(1.0 if core else 0.0, 1.0, 1.0, alpha))
	_mesh.surface_add_vertex(point)
	_corners += 1

## The shader both passes draw with: every corner is moved on screen from its point on the line, so
## that a line is as wide at room framing as from the nearby view. The pass that shows the line
## through what stands in front of it has no depth test. The other is pulled a little towards the
## camera, so that the ground a line lies on never hides it.
static func shader_code(through: bool) -> String:
	return """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled%s;
#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform vec4 colour : source_color = vec4(0.86, 0.73, 0.47, 1.0);
uniform vec4 edge_colour : source_color = vec4(0.16, 0.13, 0.09, 0.5);
uniform float core_share = 0.5;
uniform float strength = 0.85;
uniform float pull = 0.35;

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 ahead = MODELVIEW_MATRIX * vec4(VERTEX + NORMAL, 1.0);
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		view.z += pull;
	} else {
		view.xyz *= 1.0 - pull / max(-view.z, pull * 4.0);
	}
	vec4 clip = PROJECTION_MATRIX * view;
	vec4 there = PROJECTION_MATRIX * ahead;
	vec2 half_size = VIEWPORT_SIZE * 0.5;
	vec2 run = vec2(1.0, 0.0);
	if (clip.w > 0.0001 && there.w > 0.0001) {
		run = (there.xy / there.w - clip.xy / clip.w) * half_size;
	}
	float span = length(run);
	vec2 along = span > 0.0001 ? run / span : vec2(1.0, 0.0);
	vec2 across = vec2(-along.y, along.x);
	float scale = max(1.0, VIEWPORT_SIZE.y / 1080.0);
	vec2 offset = (along * UV.x + across * UV.y) * scale;
	clip.xy += offset / half_size * clip.w;
	POSITION = clip;
}

void fragment() {
	float core = (1.0 - smoothstep(core_share - 0.12, core_share + 0.12, abs(UV2.x))) * COLOR.r;
	ALBEDO = to_output(mix(srgb_in(edge_colour.rgb), srgb_in(colour.rgb), core));
	ALPHA = COLOR.a * strength * mix(edge_colour.a, 1.0, core);
}
""" % (", depth_test_disabled" if through else "")

# --- Which ways want a line ----------------------------------------------------------------------

## A room's ways that want a line, worked out once for the layout: each {"direction", "to", "fall"}.
## Every way along the ground or up or down whose room is in the same frame and is not where the
## window already shows it (jump()), unless it is RANDOM or SPECIAL, loops back to the room, either
## room is a maze's (MazeRule), or the two stand inside one place and inside_places is off: a way to another
## storey of a cave, or a level way between two of its rooms that do not touch, is no line. Nor is a way into a
## deathtrap: deathtraps are not drawn, and the way's death post at the room's side says it (RoomExits.stand_death_post();
## MAPEDIT.110, the two lines north out of 6572 and 6573 to the Canyon 6587, three cells east). With use_paths, nor is a
## way the layout draws as a trodden path (MapLayout.path_of()).
func jumps_of(id: String) -> Array:
	if _jumps.has(id):
		return _jumps[id]
	var found: Array = []
	var layout: MapLayout = _catalogue.layout
	var mazes: MazeRule = _catalogue.maze
	var rooms: Dictionary[String, Dictionary] = _catalogue.rooms
	var exits: Dictionary = rooms[id]["exits"]
	var frame: StringName = layout.frame_of(id)
	for direction: String in exits:
		if not OPPOSITE.has(direction):
			continue
		var entry: Dictionary = exits[direction]
		var flags: Array = entry.get("flags", [])
		if not "EXIT" in flags or "RANDOM" in flags or "SPECIAL" in flags:
			continue
		for to: String in entry.get("outgoing", []):
			# A way into another frame is a crossing (MapLayout.crossing), which has its own door.
			if to == id or not rooms.has(to) or layout.frame_of(to) != frame or not jump(layout, id, direction, to):
				continue
			if not inside_places and inside_place(layout, id, to):
				continue
			if mazes.is_maze(id) or mazes.is_maze(to) or MapPresentation.is_deathtrap(_catalogue, to):
				continue
			# A way drawn as a trodden path (PathRules), with use_paths: the path says where it goes, a steep one with its
			# climb (package P8).
			if use_paths and direction in Grid.SIDES:
				var path: PathRecord = layout.path_of(id, direction)
				if path != null and (path.to == to or path.from == to):
					continue
			found.append({"direction": direction, "to": to, "fall": "FALL" in flags})
	_jumps[id] = found
	return found

## jumps_of() as the character may know them: with Discovery mode on, only between rooms it has
## entered and never through a secret door it has not found, so that no line points anywhere new.
func shown_jumps(id: String) -> Array:
	var policy: DiscoveryPolicy = _catalogue.discovery
	if not policy.enabled:
		return jumps_of(id)
	if not policy.visited.has(id):
		return []
	return jumps_of(id).filter(func(way: Dictionary) -> bool:
		return policy.visited.has(str(way["to"])) and not policy.secret_unknown(_catalogue, id, str(way["direction"])))

## Whether `from` has a way `direction` to `to` that is neither a fall nor RANDOM nor SPECIAL: a way
## back that makes a line two-way.
func plain_way(from: String, direction: String, to: String) -> bool:
	var entry: Dictionary = _catalogue.rooms[from]["exits"].get(direction, {})
	var flags: Array = entry.get("flags", [])
	if "FALL" in flags or "RANDOM" in flags or "SPECIAL" in flags:
		return false
	return to in ExitRule.of_room(_catalogue.rooms, from, direction)

## Whether a way from one room to another of the same frame lands somewhere the window does not
## already show it leading: for a way along the ground, anywhere but the room across that side; for a
## way up or down, anywhere but straight over or under, a step onto a room beside it on the same level
## (STEP_REACH), or a stair to the next level at most a cell aside.
static func jump(layout: MapLayout, from: String, direction: String, to: String) -> bool:
	var side: int = Grid.SIDES.find(direction)
	if side >= 0:
		return not RectIndex.adjacent(layout, from, to, side)
	var offset: Vector3i = layout.cell_of(to) - layout.cell_of(from)
	var rise: int = 1 if direction == "up" else -1
	var aside: int = maxi(absi(offset.x), absi(offset.y))
	if offset.z == rise and aside <= 1:
		return false
	if offset.z == 0 and aside <= STEP_REACH:
		return false
	return true

# --- What was drawn ------------------------------------------------------------------------------

## What the lines of the window come to: lines, the pairs of rooms they join, how many run to a room
## of the window and how many towards one outside it, how many carry an arrowhead, the mesh's corners
## and the last build's time.
func stats() -> Dictionary:
	var pairs: Dictionary[String, bool] = {}
	var joined: int = 0
	var arrows: int = 0
	for line: Dictionary in lines:
		var ends: Array = [str(line["from"]), str(line["to"])]
		ends.sort()
		pairs["%s|%s" % ends] = true
		joined += int(bool(line["joined"]))
		arrows += int(bool(line["arrow"]))
	return {"lines": lines.size(), "pairs": pairs.size(), "joined": joined, "far": lines.size() - joined,
		"arrows": arrows, "corners": _corners, "ms": build_ms}
