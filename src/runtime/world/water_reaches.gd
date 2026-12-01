extends Node3D

# The water of the solved surface (render step R4; storage/height-field/design/render.md section 4; the bake's tools/water_bake.py):
# flat sheets at each reach's level over the bed the bake let down, and the falls and cascades where one reach steps down to the
# next. A child of WorldTerrain, in its frame, lifted as the land is (water_reach.gdshader includes world_surface.gdshaderinc and
# is one of the land's bound materials).
#
# One sheet down a river (review 2026-10-18 point 5 and E28, 8077 On a River: "the river has some explicit 'step', which are very
# sharp"): the reaches the water runs between without a real fall are one group (WaterSheet.groups()), whose sheet the bake decides
# (water_sheet.bin, bake/water_verdict.py) and this draws as it is: it slopes with the reach's floor through rapids and down a gorge,
# its vertices shared from one reach to the next: no flat slabs, no vertical steps, no square pieces where a reach is a few points long.
# A lake's lone reach is flat at its level. A sheet is the lattice quads of the fine grid with a corner in the group (water.bin's
# points), so it runs one quad past the water's points under the banks, and the banks cut the shore by the depth test: curved, where
# land meets water. Only at a real fall (water.json `falls`: a step the bake marks `fall`) the upper group's sheet ends at its lip,
# not over the lower group beside it, and the fall's sheet (waterfall.gdshader) hangs from the lip, horizontal at the upper level,
# down to the lower level.
#
# Only where the room of water is the surface's (GroundHeight.land_holds(): its plate given up): a cell whose room of water keeps
# its floor (a settlement's, a room not of whole cells, MUME_SURFACE=off) is left to that floor, so no water is drawn twice.
#
# The cost: chunks of WorldSurface.WATER_CHUNK points (8 cells), built round the point the land follows within REACH chunks, each one
# mesh for its sheets and one for its falls; built again only when the chunk round the focus changes or the layout does, a few
# chunks a frame (BUILD_PER_FRAME).

const SHADER: Shader = preload("res://src/runtime/world/shaders/water_reach.gdshader")
const FALL_SHADER: Shader = preload("res://src/runtime/world/shaders/waterfall.gdshader")
const CRASH_SHADER: Shader = preload("res://src/runtime/world/shaders/water_crash.gdshader")
## The terrains of water whose water is a reach of the bake's (tools/water_bake.py WATER_TERRAINS).
const REACH_TERRAINS: Array[String] = ["WATER", "RAPIDS", "SHALLOW"]
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

## The chunks round the focus that are built (a square of 2 REACH + 1 chunks: 7 x 8 cells = 896 units across).
const REACH: int = 3
const BUILD_PER_FRAME: int = 1
const UNIT: float = 2.0
## A fall (water.json `falls`, the bake's one decision) of FALL_LEAST or more is a curtain; the steps between joined reaches draw none (the sheet slopes).
const CASCADE_LEAST: float = 0.3
const FALL_LEAST: float = 1.2
## How far under the land a sheet's corner on the bank stands, and how far under the water's own sheet at the most.
const SHORE_DIP: float = 0.12
const SHORE_DIP_MOST: float = 0.6
## The fall's rows down, how far it leans out from the lip (units, at most), and how far under the lower level its foot goes.
const FALL_ROWS: int = 8
const FALL_PUSH: float = 0.6
const FALL_SINK: float = 0.2
## The falling water's colour, sRGB, as waterfalls.gd's DEEP on the water's tint.
const FALL_TINT := Color(0.40, 0.47, 0.48, 1.0)
## The tongue: a curtain begins ROLL_BACK units back from its lip, lying ROLL_OVER over the upper water's sheet, fading in there by the
## shader's torn lip (no ruled line) and whole by the lip, where it rolls over into the fall: the water is one from the reach into the
## curtain, and the upper sheet's straight edge at the lip is under it (the user on the trial's 16477, 8196 and 119088: "straight line
## of water abruptly ending and hanging in the air"). ROLL_ROWS rows of it.
const ROLL_BACK: float = 1.6
const ROLL_OVER: float = 0.03
const ROLL_ROWS: int = 2
## No line of a curtain is straight (the user, on the falls: "getting rid of squares look"): how far each lip point wanders out and in
## over the edge (units, hashed by where it stands), and how much wider than its lip a curtain is at its foot, at each end, for each
## unit it falls (the water spreading as it falls), at the most.
const LIP_WANDER: float = 0.45
const FOOT_SPREAD: float = 0.12
const FOOT_SPREAD_MOST: float = 1.0
## How fast the water runs (the vertex colour's b, 0 to 1): a reach with a way, at the least; more for each unit of drop of the steps
## down from it, up to RUN_PACE_MOST; more again where the sheet ramps under its level, for each unit of the ramp.
const RUN_BASE: float = 0.3
const RUN_PER_DROP: float = 0.12
const RUN_PACE_MOST: float = 0.4
const RUN_PER_RAMP: float = 0.8
## A cascade's foot (a step under FALL_LEAST, the sheet sloping down it) foams from this drop (WaterCrash's ring, no mist).
const CASCADE_FOAM: float = 0.6
## How far round its own bounds a chunk's crash is still drawn (its puffs stand up out of the foam's flat quad).
const CRASH_MARGIN: float = 8.0

var surface: WorldSurfaceScript = null
var catalogue: MapCatalogue = null
var origin := Vector3i.ZERO
var material: ShaderMaterial
var fall_material: ShaderMaterial
var cascade_material: ShaderMaterial
var crash_material: ShaderMaterial
## Built chunks: Vector2i -> Node3D (its sheets and falls).
var chunks: Dictionary = {}
var _wanted: Array[Vector2i] = []
var _focus := Vector2i(-99999, -99999)
var _layout_key: String = ""
## Steps by the chunk of their first lip point: the real falls, and the cascades whose foot foams (CASCADE_FOAM).
var _steps_by_chunk: Dictionary = {}
var _cascades_by_chunk: Dictionary = {}
## By reach id: how much faster than RUN_BASE its water runs, for the drops of the steps down from it (RUN_PER_DROP, RUN_PACE_MOST).
var _pace := PackedFloat32Array()
## Each reach's group (WaterSheet.groups()); the sheets of the chunks built (key -> the file's heights over the chunk's points).
var _group := PackedInt32Array()
var _parted: Dictionary = {}
var _sheets: Dictionary = {}
## Per cell (Vector2i x, y): whether its water is drawn here (its room of water gave up its plate, or no room of water stands there).
var _cell_drawn: Dictionary = {}
## Per cell (Vector2i x, y): whether no room of the world stands there (cell_beyond()).
var _cell_beyond: Dictionary = {}
var stats: Dictionary = {"chunks": 0, "quads": 0, "falls": 0, "build_us": 0, "most_build_us": 0}

func _init() -> void:
	name = "WaterReaches"
	# Bound to the surface as the land's rings are (WorldTerrain.configure(): the box, the heights, the origin), so its own.
	material = ShaderMaterial.new()
	material.shader = SHADER
	# The sea's water in the colour a room of the sea takes (FIX.271, MapTerrain.SEA_COLOUR), not a lake's slate green.
	material.set_shader_parameter("sea_color", SeaLevel.SEA_COLOUR)
	material.set_shader_parameter("deep_sea_color", SeaLevel.DEEP_SEA_COLOUR)
	fall_material = MaterialLibrary.shaded(FALL_SHADER)
	cascade_material = MaterialLibrary.shaded_with(FALL_SHADER, {"opacity": 0.5, "speed": 2.2})
	crash_material = MaterialLibrary.shaded(CRASH_SHADER)

## Takes up a loaded surface for a window (WorldTerrain.configure()): every chunk is built again.
func configure(loaded: WorldSurfaceScript, map: MapCatalogue, window_origin: Vector3i) -> void:
	surface = loaded
	catalogue = map
	origin = window_origin
	clear()
	_steps_by_chunk = {}
	_cascades_by_chunk = {}
	_sheets = {}
	if not has_water():
		return
	_group = WaterSheet.groups(surface.water_levels.size() - 1, surface.water_steps)
	_parted = WaterSheet.apart(surface.water_steps)
	_pace = PackedFloat32Array()
	_pace.resize(surface.water_levels.size())
	for step: Variant in surface.water_steps:
		var from: int = int((step as Dictionary).get("upper", 0))
		if from > 0 and from < _pace.size():
			_pace[from] = minf(_pace[from] + float((step as Dictionary).get("drop", 0.0)) * RUN_PER_DROP, RUN_PACE_MOST)
	var chunk: int = WorldSurfaceScript.WATER_CHUNK
	# the curtains the bake hangs (water.json `falls`), and the cascades whose foot foams (the steps it did not mark a fall)
	for k: int in range(surface.water_falls.size()):
		var lip: Array = (surface.water_falls[k] as Dictionary).get("lip", [])
		if lip.is_empty():
			continue
		var key := Vector2i(int(lip[0][0]) / chunk, int(lip[0][1]) / chunk)
		var list: Array = _steps_by_chunk.get(key, [])
		list.append(k)
		_steps_by_chunk[key] = list
	for k: int in range(surface.water_steps.size()):
		var step: Dictionary = surface.water_steps[k]
		var lip: Array = step.get("lip", [])
		if lip.is_empty() or bool(step.get("fall", false)) or float(step.get("drop", 0.0)) < CASCADE_FOAM or not bool(step.get("across", true)):
			continue
		var key := Vector2i(int(lip[0][0]) / chunk, int(lip[0][1]) / chunk)
		var list: Array = _cascades_by_chunk.get(key, [])
		list.append(k)
		_cascades_by_chunk[key] = list

## MUME_WATER=off draws none of it (the before of a capture on the same bake), MUME_WATER=sheets the sheets without the steps' falls
## (BakeFolder.water_mode()).
var mode: String = BakeFolder.water_mode()

func has_water() -> bool:
	return mode != "off" and surface != null and surface.loaded and not surface.water_chunks.is_empty()

func clear() -> void:
	for node: Variant in chunks.values():
		(node as Node).queue_free()
	chunks = {}
	_sheets = {}
	_wanted = []
	_focus = Vector2i(-99999, -99999)
	_cell_drawn = {}
	_cell_beyond = {}
	RenderingServer.global_shader_parameter_set("water_level_rect", Vector4.ZERO)

## Each frame (WorldTerrain.process_frame_work()): `at` the point the land follows, in WorldTerrain's XZ.
func follow(at: Vector2) -> void:
	if not has_water() or catalogue == null or catalogue.layout == null or catalogue.layout.ground == null \
			or not catalogue.layout.ground.owns_any():
		if not chunks.is_empty():
			clear()
		return
	var layout_key: String = "%d|%d" % [catalogue.layout.get_instance_id(), catalogue.layout.version]
	if layout_key != _layout_key:
		_layout_key = layout_key
		clear()
	var chunk: int = WorldSurfaceScript.WATER_CHUNK
	var scene: Vector2 = at + Vector2(get_parent_node_3d().global_position.x, get_parent_node_3d().global_position.z) if get_parent_node_3d() != null else at
	var cell := Vector2(scene.x / Grid.SIZE + origin.x, -scene.y / Grid.SIZE + origin.y)
	var point := Vector2((cell.x - (surface.west - 0.5)) * 8.0 - 0.5, ((surface.north + 0.5) - cell.y) * 8.0 - 0.5)
	var focus := Vector2i(floori(point.x / chunk), floori(point.y / chunk))
	if focus != _focus:
		_focus = focus
		_wanted = []
		var keep: Dictionary = {}
		for dy: int in range(-REACH, REACH + 1):
			for dx: int in range(-REACH, REACH + 1):
				var key := focus + Vector2i(dx, dy)
				keep[key] = true
				if not chunks.has(key):
					_wanted.append(key)
		for key: Variant in chunks.keys():
			if not keep.has(key):
				(chunks[key] as Node).queue_free()
				chunks.erase(key)
				_sheets.erase(key)
		publish_levels(focus)
		# Nearest first.
		_wanted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - focus).length_squared() > (b - focus).length_squared())
	var built: int = 0
	while not _wanted.is_empty() and built < BUILD_PER_FRAME:
		var key: Vector2i = _wanted.pop_back()
		build_chunk(key)
		built += 1
		# Every chunk round the focus built: the land's shader takes the sheets' heights (publish_levels()).
		if _wanted.is_empty():
			publish_levels(_focus)

## The reaches' levels round the focus for the land's shader (render.md 4.3: the bed and the wet shore painted by `ground < level`, not by
## the classes): the global `water_level_near`, RF, one texel a fine point over the built chunks, the reach's level or DRY; and
## `water_level_rect` (its west and north edges in cells, its size in cells, 1 when set), the convention of NearWindow.rect().
const DRY: float = -10000.0
var level_texture: ImageTexture
func publish_levels(focus: Vector2i) -> void:
	var chunk: int = WorldSurfaceScript.WATER_CHUNK
	var span: int = (2 * REACH + 1) * chunk
	var i0: int = (focus.x - REACH) * chunk
	var j0: int = (focus.y - REACH) * chunk
	var values := PackedFloat32Array()
	values.resize(span * span)
	values.fill(DRY)
	var levels: PackedFloat32Array = surface.water_levels
	for dy: int in range(-REACH, REACH + 1):
		for dx: int in range(-REACH, REACH + 1):
			var key: Vector2i = focus + Vector2i(dx, dy)
			var runs: PackedInt32Array = surface.water_chunks.get(key, PackedInt32Array())
			# The sheet's own height where the chunk is built (its slope down a river), else the reach's level.
			var sheet: PackedFloat32Array = _sheets.get(key, PackedFloat32Array())
			var side: int = chunk + 1
			for k: int in range(0, runs.size(), 4):
				var row: int = (runs[k] - j0) * span
				var level: float = levels[runs[k + 3]]
				for i: int in range(runs[k + 1] - i0, runs[k + 1] + runs[k + 2] - i0):
					var at: float = level
					if not sheet.is_empty():
						var own: float = sheet[(runs[k] - key.y * chunk) * side + (i + i0 - key.x * chunk)]
						if not is_nan(own):
							at = own
					values[row + i] = at
	var image := Image.create_from_data(span, span, false, Image.FORMAT_RF, values.to_byte_array())
	if level_texture == null or level_texture.get_width() != span:
		level_texture = ImageTexture.create_from_image(image)
	else:
		level_texture.update(image)
	RenderingServer.global_shader_parameter_set("water_level_near", level_texture)
	RenderingServer.global_shader_parameter_set("water_level_rect", Vector4(surface.west - 0.5 + i0 / 8.0, surface.north + 0.5 - j0 / 8.0, span / 8.0, 1.0))

## Builds every chunk round `at` at once (the probes and the tests).
func build_all(at: Vector2) -> void:
	follow(at)
	while not _wanted.is_empty():
		build_chunk(_wanted.pop_back())
	publish_levels(_focus)

func point_scene(i: float, j: float) -> Vector2:
	var cell_x: float = float(surface.west) - 0.5 + (i + 0.5) / 8.0
	var cell_y: float = float(surface.north) + 0.5 - (j + 0.5) / 8.0
	return Vector2((cell_x - origin.x) * Grid.SIZE, -(cell_y - origin.y) * Grid.SIZE)

## Whether the water in cell (x, y) is drawn here: no room of water of storey 0 there keeps its floor.
func cell_drawn(x: int, y: int) -> bool:
	var key := Vector2i(x, y)
	if _cell_drawn.has(key):
		return _cell_drawn[key]
	var drawn: bool = true
	var layout: MapLayout = catalogue.layout
	for id: String in layout.rooms_at(MapLayout.WORLD, Vector3i(x, y, 0)):
		if layout.storey_of(id) == 0 and layout.terrain_of(id) in REACH_TERRAINS and not layout.ground.land_holds(id):
			drawn = false
			break
	_cell_drawn[key] = drawn
	return drawn

## Whether no room of the world stands in cell (x, y), on the storeys round the ground, and the land draws the sea there: the sea's water
## there is the deep sea, which cannot be entered, and the world's terrain draws it (FIX.298: the sea reach runs SEA_REACH past an open
## side, bake/open_sides.py, and its sheet drew it as the rooms' sea out there, so the line between the two seas stood most of a cell past
## the rooms). Where the land draws no sea (a river's course out of the rooms, the Lhun's RV.12 east of 104303) the sheet is the water
## and stays: hidden there, cell by cell, it left squares of the land's paint in the water (FIX.372).
func cell_beyond(x: int, y: int) -> bool:
	var key := Vector2i(x, y)
	if not _cell_beyond.has(key):
		_cell_beyond[key] = sea_beyond(catalogue.layout, x, y) and LandClasses.is_sea(surface.class_at(x, y))
	return _cell_beyond[key]

## How far (cells) the rooms' sea blends into the world's deep sea past their side, and how far that line wanders in or out.
const EDGE_BLEND: float = 0.5
const EDGE_WANDER: float = 0.2

## How much of the world's deep sea's look the rooms' sea takes at a point (fx, fy in cells, the point's own: cell x spans x..x+1): 1 at
## the side of a cell past the rooms (cell_beyond()), easing to 0 EDGE_BLEND in, along a line that wanders (UV2.x, water_reach.gdshader's
## open_sea). The two seas stay two (FEAT.54: the line between the water that can be entered and the water that cannot), but the rooms'
## sea no longer ends in a square edge over the deep (the user, 2026-11-12, at the Gulf of Lhun by 110559: "do NOT undo the old decision").
func edge_blend(fx: float, fy: float) -> float:
	var cx: int = floori(fx)
	var cy: int = floori(fy)
	var nearest: float = INF
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if not cell_beyond(cx + dx, cy + dy):
				continue
			var ox: float = maxf(maxf(float(cx + dx) - fx, fx - float(cx + dx + 1)), 0.0)
			var oy: float = maxf(maxf(float(cy + dy) - fy, fy - float(cy + dy + 1)), 0.0)
			nearest = minf(nearest, Vector2(ox, oy).length())
	if is_inf(nearest):
		return 0.0
	var wander: float = EDGE_WANDER * sin(fx * 2.3 + fy * 1.1) * sin(fy * 1.9 - fx * 0.7)
	return 1.0 - clampf((nearest + wander) / EDGE_BLEND, 0.0, 1.0)

## cell_beyond() of `layout`: no room of the world stands in cell (x, y) on the storeys round the ground (-1 to 1).
static func sea_beyond(layout: MapLayout, x: int, y: int) -> bool:
	for z: int in range(-1, 2):
		if not layout.rooms_at(MapLayout.WORLD, Vector3i(x, y, z)).is_empty():
			return false
	return true

func build_chunk(key: Vector2i) -> void:
	var started: int = Time.get_ticks_usec()
	var chunk: int = WorldSurfaceScript.WATER_CHUNK
	var size: int = chunk + 1
	var i0: int = key.x * chunk
	var j0: int = key.y * chunk
	# The reach of each of the chunk's points and of the row and column after it (the next chunks' first ones), and the bake's sheet there
	# (water_sheet.bin: the water's, and the dry points beside it); NAN where the world has none (a pack without the file draws flat).
	var labels := PackedInt32Array()
	labels.resize(size * size)
	var sheet := PackedFloat32Array()
	sheet.resize(size * size)
	var any: bool = false
	for j: int in range(size):
		for i: int in range(size):
			var r: int = surface.reach_at(i0 + i, j0 + j)
			labels[j * size + i] = r
			sheet[j * size + i] = surface.sheet_height_at(i0 + i, j0 + j)
			any = any or r > 0
	var holder := Node3D.new()
	holder.name = "Water_%d_%d" % [key.x, key.y]
	add_child(holder)
	chunks[key] = holder
	if not any:
		return
	var levels: PackedFloat32Array = surface.water_levels
	_sheets[key] = sheet
	# Cells whose room of water keeps its floor draw nothing here.
	var west: int = surface.west
	var north: int = surface.north
	for cj: int in range(0, size, 8):
		for ci: int in range(0, size, 8):
			if not cell_drawn(west + (i0 + ci) / 8, north - (j0 + cj) / 8):
				for j: int in range(cj, mini(cj + 8, size)):
					for i: int in range(ci, mini(ci + 8, size)):
						labels[j * size + i] = 0
	var flows: PackedVector2Array = surface.water_flows
	var base: Vector2 = point_scene(i0, j0)
	var parent: Node3D = get_parent_node_3d()
	var shift := Vector2(parent.global_position.x, parent.global_position.z) if parent != null and parent.is_inside_tree() else Vector2.ZERO
	holder.position = Vector3(base.x - shift.x, 0.0, base.y - shift.y)
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()
	var index_of: Dictionary = {}
	var quads: int = 0
	for j: int in range(chunk):
		for i: int in range(chunk):
			var a: int = labels[j * size + i]
			var b: int = labels[j * size + i + 1]
			var c: int = labels[(j + 1) * size + i]
			var d: int = labels[(j + 1) * size + i + 1]
			if a == 0 and b == 0 and c == 0 and d == 0:
				continue
			# The sheets over the quad: one for each set of its reaches that run into one another (WaterSheet.joined()), keyed by
			# the lowest of them; only the lowest sheet is drawn over it (a real fall's upper sheet ends at its lip).
			var lowest: float = INF
			var sheets_here: Dictionary = {}
			for r: int in [a, b, c, d]:
				if r <= 0:
					continue
				lowest = minf(lowest, levels[r])
				var placed: bool = false
				for other: Variant in sheets_here.keys():
					if WaterSheet.joined(r, int(other), _group, _parted):
						if levels[r] < levels[int(other)]:
							sheets_here.erase(other)
							sheets_here[r] = true
						placed = true
						break
				if not placed:
					sheets_here[r] = true
			for low_reach: Variant in sheets_here:
				var reach: int = int(low_reach)
				if levels[reach] > lowest + 0.02:
					continue
				var g: int = _group[reach]
				var corner: Array[int] = []
				for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					# A vertex shared by every quad of the group (one sheet down the river); apart at a fall within one group.
					var own: int = labels[q.y * size + q.x]
					var mine: bool = own > 0 and WaterSheet.joined(reach, own, _group, _parted)
					var vkey := Vector3i(q.x, q.y, g if mine or own <= 0 else -reach)
					if not index_of.has(vkey):
						index_of[vkey] = vertices.size()
						# the bake's sheet at the corner: the water's own, or beside the water the lowest sheet next to it; the reach's level
						# where the corner is another sheet's water (across a fall) or the world has no file
						var height: float = sheet[q.y * size + q.x] if mine or own <= 0 else NAN
						if is_nan(height):
							height = levels[reach]
						# A corner on the land (the sheet runs a quad past the water): a little under the land there, so the shore is
						# where the sheet meets the bank inside the quad, wandering with the land, not along the lattice's line (review
						# 2026-10-18 at 7658: "the water got in general very edgy"); never more than SHORE_DIP_MOST under the water.
						if own <= 0 and surface.fine != null:
							var land: float = surface.fine.get_pixel(clampi(i0 + q.x, 0, surface.fine.get_width() - 1),
								clampi(j0 + q.y, 0, surface.fine.get_height() - 1)).r
							height = maxf(minf(height, land - SHORE_DIP), height - SHORE_DIP_MOST)
						var at: Vector2 = point_scene(i0 + q.x, j0 + q.y) - base
						vertices.append(Vector3(at.x, height, at.y))
						var flow: Vector2 = flows[reach] if reach < flows.size() else Vector2.ZERO
						# Running where the sheet slopes (a rapid down a gorge), as much as by the reach's own flow; a marsh's water lies still
						# (FEAT.93: no pale streaks where its pools meet at another level) and is drawn shallow and green (COLOR.a 0).
						var marsh: bool = reach < surface.water_marsh.size() and surface.water_marsh[reach] == 1
						# How fast it runs (water_reach.gdshader's current and white water): a reach with a way at RUN_BASE, more for the drop it
						# runs down to the next (_pace), and most where the sheet ramps down a step (a rapid, a cascade).
						var running: float = 0.0 if marsh else clampf((RUN_BASE if flow.length() > 0.01 else 0.0) + _pace[reach]
							+ absf(height - levels[reach]) * RUN_PER_RAMP, 0.0, 1.0)
						colours.append(Color(flow.x * 0.5 + 0.5, -flow.y * 0.5 + 0.5, running, 0.0 if marsh else 1.0))
						# The sea's water (water.json `sea`, FIX.271): drawn as the sea, UV.x 1 (water_reach.gdshader's sea); where no room
						# of the world stands, UV.y 1: not drawn, the world's deep sea under it is the water there (FIX.298).
						# (by the corner's own water where it has some: a vertex two reaches share at a join takes its own reach's look, not
						# the look of whichever quad built it first, FIX.372)
						var look: int = own if own > 0 else reach
						var of_sea: bool = look < surface.water_sea.size() and surface.water_sea[look] == 1
						var cell_x: int = floori(float(surface.west) + (i0 + q.x + 0.5) / 8.0)
						var cell_y: int = floori(float(surface.north) + 1.0 - (j0 + q.y + 0.5) / 8.0)
						var beyond: bool = of_sea and cell_beyond(cell_x, cell_y)
						uvs.append(Vector2(1.0 if of_sea else 0.0, 1.0 if beyond else 0.0))
						uv2s.append(Vector2(edge_blend(float(surface.west) + (i0 + q.x + 0.5) / 8.0,
							float(surface.north) + 1.0 - (j0 + q.y + 0.5) / 8.0) if of_sea else 0.0, 0.0))
					corner.append(index_of[vkey])
				indices.append_array(PackedInt32Array([corner[0], corner[1], corner[2], corner[0], corner[2], corner[3]]))
				quads += 1
	if quads > 0:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		var normals := PackedVector3Array()
		normals.resize(vertices.size())
		normals.fill(Vector3.UP)
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colours
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var view := MeshInstance3D.new()
		view.name = "Sheets"
		view.mesh = mesh
		view.material_override = material
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.set_meta("decorative", true)
		holder.add_child(view)
	var falls: int = 0 if mode == "sheets" else build_falls(key, holder, base, labels, size, i0, j0)
	var spent: int = Time.get_ticks_usec() - started
	stats["chunks"] = chunks.size()
	stats["quads"] = int(stats["quads"]) + quads
	stats["falls"] = int(stats["falls"]) + falls
	stats["build_us"] = int(stats["build_us"]) + spent
	stats["most_build_us"] = maxi(int(stats["most_build_us"]), spent)

## The sheets of the chunk's steps (water.json `steps` whose first lip point is in it): from the upper reach's lip, horizontal at its
## level, leaning out a little and down over the sill to under the lower level. Returns how many.
func build_falls(key: Vector2i, holder: Node3D, base: Vector2, labels: PackedInt32Array, size: int, i0: int, j0: int) -> int:
	var made: int = 0
	var steep := SurfaceTool.new()
	var gentle := SurfaceTool.new()
	var crash := SurfaceTool.new()
	steep.begin(Mesh.PRIMITIVE_TRIANGLES)
	gentle.begin(Mesh.PRIMITIVE_TRIANGLES)
	crash.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any_steep: bool = false
	var any_gentle: bool = false
	var any_crash: bool = cascade_foam(key, crash, base) > 0
	var levels: PackedFloat32Array = surface.water_levels
	for k: Variant in _steps_by_chunk.get(key, []):
		var step: Dictionary = surface.water_falls[int(k)]
		var lip_points: Array = step.get("lip", [])
		var foot_points: Array = step.get("foot", [])
		var upper: int = int(step.get("upper", 0))
		var lower: int = int(step.get("lower", 0))
		if upper <= 0 or lower <= 0 or upper >= levels.size() or lower >= levels.size():
			continue
		var top: float = levels[upper]
		var bottom: float = levels[lower]
		var drop: float = top - bottom
		var lip: Array[Vector2] = []
		for p: Variant in lip_points:
			var i: int = int(p[0])
			var j: int = int(p[1])
			# Only where this chunk draws the water (a cell keeping its floor draws its own).
			if not cell_drawn(surface.west + i / 8, surface.north - j / 8):
				continue
			lip.append(Vector2(i, j))
		if lip.size() < 1:
			continue
		var feet: Dictionary = {}
		for p: Variant in foot_points:
			feet[Vector2i(int(p[0]), int(p[1]))] = true
		var tool: SurfaceTool = steep if drop >= FALL_LEAST else gentle
		var horizontal: float = UNIT + FALL_PUSH * clampf(drop / 3.0, 0.3, 1.0)
		var rows: int = FALL_ROWS if drop >= FALL_LEAST else 3
		var drawn_any: bool = false
		var chains: Array = lip_chains(lip)
		# A step the bake judged across (`across`, its own `way`) whose every chain turns off that way (a lip round a corner: 1477 to 1478,
		# 7.2 high, drawn by nobody) still falls from its chain that turns the least.
		var rescue: int = -1
		var step_way: Array = step.get("way", [])
		if step_way.size() == 2 and bool(step.get("across", true)):
			var along := Vector3(float(step_way[0]), 0.0, -float(step_way[1])).normalized()
			var best: float = -2.0
			for c: int in range(chains.size()):
				var chain_way: Vector3 = chain_way_of(chains[c], feet)
				if chain_way == Vector3.ZERO:
					continue
				var dot: float = chain_way.dot(along)
				if dot >= 0.3:
					rescue = -1
					break
				if dot > best:
					best = dot
					rescue = c
		for c: int in range(chains.size()):
			var chain: Array[Vector2] = chains[c]
			# Each lip point falls toward its own foot points (the lower reach's beside it), the way smoothed along the lip.
			var outs: Array[Vector3] = []
			for p: Vector2 in chain:
				var way: Vector2 = point_way(p, feet)
				outs.append(Vector3(way.x, 0.0, way.y))
			# One way for the whole chain (point j grows southward, the scene's +z: the way in points is the way in the scene): a way per
			# column fanned the sheet out round a lip's corners into cones.
			var mean_way := Vector3.ZERO
			for way: Vector3 in outs:
				mean_way += way
			mean_way = mean_way.normalized() if mean_way.length() > 0.01 else Vector3.ZERO
			for n: int in range(outs.size()):
				outs[n] = mean_way
			var tops: Array[Vector3] = []
			var spans: Array[float] = []
			var ways: Array[Vector3] = []
			var run: float = 0.0
			for n: int in range(chain.size()):
				var at: Vector2 = point_scene(chain[n].x, chain[n].y) - base
				var here := Vector3(at.x, top + 0.02, at.y)
				# Each lip point a little out over the edge or back from it, by where it stands: no ruled lip.
				here += mean_way * (lip_hash(chain[n], 3) - 0.5) * 2.0 * LIP_WANDER
				if n > 0:
					run += Vector2(here.x - tops[tops.size() - 1].x, here.z - tops[tops.size() - 1].z).length()
				tops.append(here)
				spans.append(run)
				ways.append(outs[n])
			if ways.is_empty() or ways[0] == Vector3.ZERO:
				continue
			# A fall goes the way its water runs: a step whose lip runs along the channel (two reaches side by side, a pool beside the
			# stream) is no fall across it (the way in the scene is (east, -north)). The bake gives each step its own way (water.json
			# `way`, `across`: the river's line over the step), else the upper reach's (the sum of a long reach's ways may point anywhere).
			if not bool(step.get("across", true)):
				continue
			var flow: Vector2 = surface.water_flows[upper] if upper < surface.water_flows.size() else Vector2.ZERO
			if step_way.size() == 2:
				flow = Vector2(float(step_way[0]), float(step_way[1]))
			if flow.length() > 0.5:
				var mean := Vector3.ZERO
				for way: Vector3 in ways:
					mean += way
				if mean.normalized().dot(Vector3(flow.x, 0.0, -flow.y).normalized()) < 0.3 and c != rescue:
					continue
			# A half point out past either end, so a lip one point long still has its width, its sides torn by the shader.
			var first_side: Vector3 = (tops[0] - tops[1]).normalized() if tops.size() > 1 else Vector3(ways[0].z, 0.0, -ways[0].x)
			var last_side: Vector3 = (tops[tops.size() - 1] - tops[tops.size() - 2]).normalized() if tops.size() > 1 else -first_side
			tops.insert(0, tops[0] + first_side * UNIT * 0.3)
			spans.insert(0, -UNIT * 0.3)
			ways.insert(0, ways[0])
			tops.append(tops[tops.size() - 1] + last_side * UNIT * 0.3)
			spans.append(run + UNIT * 0.3)
			ways.append(ways[ways.size() - 1])
			var half: float = run * 0.5 + UNIT * 0.3
			for n: int in range(spans.size()):
				spans[n] -= run * 0.5
			# The two end columns spread out as the water falls (the curtain wider at its foot than at its lip), the rest stay.
			var spread: float = minf(FOOT_SPREAD * drop, FOOT_SPREAD_MOST)
			var widen: Array[Vector3] = []
			for n: int in range(tops.size()):
				widen.append(first_side * spread if n == 0 else (last_side * spread if n == tops.size() - 1 else Vector3.ZERO))
			# The rows: the tongue's over the upper water (ROLL_ROWS, `t` under 0: ROLL_BACK back from the lip at t -1), then the fall's.
			# How far along the water each row is (the shader's "fallen"): along the tongue, then down the fall.
			for r: int in range(ROLL_ROWS + rows):
				var t0: float = float(r - ROLL_ROWS) / (ROLL_ROWS if r < ROLL_ROWS else rows)
				var t1: float = float(r + 1 - ROLL_ROWS) / (ROLL_ROWS if r < ROLL_ROWS else rows)
				for n: int in range(tops.size() - 1):
					var quad: Array[Vector3] = [sheet_point(tops[n], ways[n], t0, drop, horizontal) + widen[n] * maxf(t0, 0.0),
						sheet_point(tops[n + 1], ways[n + 1], t0, drop, horizontal) + widen[n + 1] * maxf(t0, 0.0),
						sheet_point(tops[n + 1], ways[n + 1], t1, drop, horizontal) + widen[n + 1] * maxf(t1, 0.0),
						sheet_point(tops[n], ways[n], t1, drop, horizontal) + widen[n] * maxf(t1, 0.0)]
					var ts: Array[float] = [t0, t0, t1, t1]
					var columns: Array[int] = [n, n + 1, n + 1, n]
					for corner: int in [0, 1, 2, 0, 2, 3]:
						var column: int = columns[corner]
						var grown: float = spread * maxf(ts[corner], 0.0)
						var x: float = spans[column] + (-grown if column == 0 else (grown if column == tops.size() - 1 else 0.0))
						var along_water: float = ROLL_BACK * (1.0 + ts[corner]) if ts[corner] < 0.0 else ROLL_BACK + top - quad[corner].y
						tool.set_color(FALL_TINT)
						tool.set_uv(Vector2(x, along_water))
						tool.set_uv2(Vector2(half + grown, drop + FALL_SINK + ROLL_BACK))
						tool.set_normal(-ways[n] if ts[corner] >= 0.0 else Vector3.UP)
						tool.add_vertex(quad[corner])
			# The crash at its foot (WaterCrash): the foam ring on the pool, the spray and a big fall's cloud.
			var mid: Vector3 = (tops[1] + tops[tops.size() - 2]) * 0.5
			var foot: Vector3 = fall_point(mid, ways[0], 1.0, drop, horizontal)
			foot.y = bottom
			WaterCrash.add(crash, foot, ways[0], run + UNIT + spread * 2.0, drop, int(chain[0].x) * 7919 + int(chain[0].y))
			any_crash = true
			drawn_any = true
		if not drawn_any:
			continue
		if drop >= FALL_LEAST:
			any_steep = true
		else:
			any_gentle = true
		made += 1
	for pair: Array in [[steep, any_steep, fall_material, "Falls"], [gentle, any_gentle, cascade_material, "Cascades"],
			[crash, any_crash, crash_material, "Crash"]]:
		if not bool(pair[1]):
			continue
		var view := MeshInstance3D.new()
		view.name = str(pair[3])
		view.mesh = (pair[0] as SurfaceTool).commit()
		view.material_override = pair[2]
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.set_meta("decorative", true)
		if pair[0] == crash:
			view.extra_cull_margin = CRASH_MARGIN
		holder.add_child(view)
	return made

## The foam at the feet of the chunk's cascades (the steps the sheet slopes down, CASCADE_FOAM or more: WaterCrash's ring alone, a
## cascade throws no mist), added to `crash`. Returns how many.
func cascade_foam(key: Vector2i, crash: SurfaceTool, base: Vector2) -> int:
	var made: int = 0
	var levels: PackedFloat32Array = surface.water_levels
	for k: Variant in _cascades_by_chunk.get(key, []):
		var step: Dictionary = surface.water_steps[int(k)]
		var upper: int = int(step.get("upper", 0))
		var lower: int = int(step.get("lower", 0))
		var way: Array = step.get("way", [])
		if upper <= 0 or lower <= 0 or upper >= levels.size() or lower >= levels.size() or way.size() != 2:
			continue
		var middle := Vector2.ZERO
		var count: int = 0
		for p: Variant in step.get("lip", []):
			if cell_drawn(surface.west + int(p[0]) / 8, surface.north - int(p[1]) / 8):
				middle += point_scene(float(p[0]), float(p[1])) - base
				count += 1
		if count == 0:
			continue
		middle /= count
		# The step's way (east, north) in the scene (x east, z south), the foam half a point down it, at the lower water.
		var out := Vector3(float(way[0]), 0.0, -float(way[1])).normalized()
		if out == Vector3.ZERO:
			continue
		var foot := Vector3(middle.x, levels[lower], middle.y) + out * UNIT * 0.5
		WaterCrash.add(crash, foot, out, count * UNIT, levels[upper] - levels[lower], int(k))
		made += 1
	return made

## A whole number hash of a lip point and a salt, 0 to 1 (no sine hash).
static func lip_hash(p: Vector2, salt: int) -> float:
	return ValueHash.cell(int(p.x), int(p.y), salt)

## The way a chain of a lip falls: the sum of the ways from its points to the foot points beside them, normalised (in the scene: the
## way in points is the way in the scene); ZERO where no foot is beside it.
static func chain_way_of(chain: Array, feet: Dictionary) -> Vector3:
	var way := Vector2.ZERO
	for p: Variant in chain:
		way += point_way(p as Vector2, feet)
	return Vector3(way.x, 0.0, way.y).normalized() if way.length() > 0.01 else Vector3.ZERO

## The way from one lip point to the foot points beside it (the sum of the steps to them); a foot only on a diagonal counts where none
## is on a side (two reaches met at a corner: 1469 to 1470, 7.2 high, one lip point).
static func point_way(p: Vector2, feet: Dictionary) -> Vector2:
	var way := Vector2.ZERO
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if feet.has(Vector2i(p) + d):
			way += Vector2(d)
	if way == Vector2.ZERO:
		for d: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			if feet.has(Vector2i(p) + d):
				way += Vector2(d)
	return way

## The lip's points in chains, each point to the nearest unvisited one within a diagonal step (a lip that curves round a pool stays
## in order; one broken by a gap is two chains), from an end.
static func lip_chains(points: Array[Vector2]) -> Array:
	var left: Array[Vector2] = points.duplicate()
	var chains: Array = []
	while not left.is_empty():
		# Start from an end: the point with the fewest others beside it.
		var start: int = 0
		var fewest: int = 99
		for n: int in range(left.size()):
			var beside: int = 0
			for m: int in range(left.size()):
				if m != n and left[n].distance_squared_to(left[m]) <= 2.01:
					beside += 1
			if beside < fewest:
				fewest = beside
				start = n
		var chain: Array[Vector2] = [left[start]]
		left.remove_at(start)
		while true:
			var best: int = -1
			var best_d: float = 2.01
			for m: int in range(left.size()):
				var d: float = chain[chain.size() - 1].distance_squared_to(left[m])
				if d <= best_d:
					best_d = d
					best = m
			if best < 0:
				break
			chain.append(left[best])
			left.remove_at(best)
		chains.append(chain)
	return chains

## A point of a curtain's sheet at `t`: on the tongue for `t` -1 to 0 (ROLL_BACK back from the lip to the lip, ROLL_OVER over the upper
## water), down the fall from 0 (fall_point()).
static func sheet_point(top: Vector3, out: Vector3, t: float, drop: float, horizontal: float) -> Vector3:
	if t < 0.0:
		return top + Vector3.UP * ROLL_OVER + out * ROLL_BACK * t
	return fall_point(top, out, t, drop, horizontal)

## A point of a step's sheet `t` (0 the lip, 1 the foot) of the way down: it leaves the lip level and leaning out (a curtain's arc,
## more for a long fall), falls ever faster, and ends FALL_SINK under the lower level, `horizontal` out from the lip.
static func fall_point(top: Vector3, out: Vector3, t: float, drop: float, horizontal: float) -> Vector3:
	var fallen: float = (drop + FALL_SINK) * pow(t, 1.6)
	var lean: float = horizontal * (0.55 * sqrt(t) + 0.45 * t)
	return Vector3(top.x, top.y - fallen, top.z) + out * lean
