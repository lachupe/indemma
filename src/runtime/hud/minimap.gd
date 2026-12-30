class_name Minimap
extends Control


var pointer := CameraPointer.new()

signal room_menu_requested(id: String, at: Vector2)
signal room_pressed(id: String)
signal room_travel_requested(id: String)
signal compass_clicked
signal find_requested
signal close_requested
signal corner_size_changed
signal corner_size_kept
var take_presses: Callable

const RADIUS: int = 8
const CLEARED: String = "Minimap.forgotten"
const CORNER_SHARE: float = 0.26
const CORNER_MIN: float = 140.0
const DEFAULT_MIN: float = 236.0
const CORNER_SIZE_KEY: String = "minimap_size"
const CORNER_WIDTH_KEY: String = "minimap_width"
const CORNER_HEIGHT_KEY: String = "minimap_height"
const LARGE_SCALE: float = 1.5
const TILE: int = 8
const TILES_KEPT: int = 3
const ZOOM_STEP: float = 0.9
const ZOOM_LEAST: float = 0.5
const ZOOM_MOST: float = 3.0
const ZOOM_SETTLE: float = 0.25
const REFRESH_TILES: int = 24
const NEW_TILES: int = 16
const NEW_TILES_USEC: int = 8000
const EDGE_OPEN: int = 0
const EDGE_WALL: int = 1
const EDGE_DOOR: int = 2
const SHOP_FLAGS: PackedStringArray = ["SHOP", "FOOD_SHOP", "WEAPON_SHOP", "ARMOUR_SHOP", "PET_SHOP"]
const GUILD_FLAGS: PackedStringArray = ["GUILD", "MAGE_GUILD", "CLERIC_GUILD", "SCOUT_GUILD", "WARRIOR_GUILD", "RANGER_GUILD"]
const MAIN_LEVEL: int = 0
const CORNER_MARK_CLASSES: PackedStringArray = ["PLACE", "LOCALITY", "RIVER", "ROAD"]
const MARK_LEAST_CELL: Dictionary[String, float] = {"PLACE": 5.0, "LOCALITY": 5.0, "RIVER": 5.0, "ROAD": 5.0,
	"HERB": 14.0, "MOB": 14.0, "OBJECT": 14.0, "COMMENT": 14.0, "ACTION": 14.0, "GENERIC": 14.0}
const MARK_REACH: int = 2
const MARK_TOKENS: Dictionary[String, StringName] = {"HERB": &"map_mark_herb", "MOB": &"map_mark_mob",
	"OBJECT": &"map_mark_object", "COMMENT": &"map_mark_comment", "RIVER": &"map_water", "ROAD": &"map_road"}
const MARK_ALPHA: float = 0.55
const WATER_TOKENS: Dictionary[String, StringName] = {
	"WATER": &"map_water", "SHALLOW": &"map_shallow", "RAPIDS": &"map_rapids", "UNDERWATER": &"map_underwater",
}

var source: MinimapSource = null
var show_all: bool = false
var palette: HudPalette = null
var centre: String = ""
var body: String = ""
var large: bool = false
var resize_grip := DockGrip.new()
var left_grip := DockGrip.new()
var bottom_grip := DockGrip.new()
var _preferred_size := Vector2.ZERO
var _corner_limit := Vector2.ZERO
var _resize_from := Vector2.ZERO
var _size_from := Vector2.ZERO
var _resize_changed: bool = false
var frame := HBoxContainer.new()
var frame_place := HudStyle.text("", HudStyle.SMALL_SIZE, &"title")
var find_button := Button.new()
var recentre_button := Button.new()
var map_button := Button.new()
var close_button := Button.new()
var large_cell: float = 0.0
var heading: float = NAN
var corner_zoom: float = 1.0
var large_zoom: float = 1.0
var pan := Vector2.ZERO
var group_members: Array[Dictionary] = []
var group_own: int = 0
var group_place: Callable
var group_changes: int = 0
var track_data: Dictionary = {}
var _cells: Dictionary[String, Dictionary] = {}
var _tiles: Dictionary[Vector3i, Array] = {}
var _behind: Dictionary[Vector3i, Array] = {}
var _tile_base: float = 0.0
var _settle: float = 0.0
var _filling: bool = false
var _preload_enabled: bool = false
var _preparation: Preparation
var preparation_times: Dictionary[String, int] = {}
var _preparing: bool = false
var _progress := Vector2i.ZERO
var _wanted: Dictionary[Vector3i, bool] = {}
var _wanted_behind: Dictionary[Vector3i, bool] = {}
var _here := Vector2.ZERO
var _looks: int = 0
var tile_budget_usec: int = NEW_TILES_USEC
var _placing: bool = false
var _extent: Dictionary[int, Rect2i] = {}
var _entrances: Array[Dictionary] = []
## The same by level and square (MinimapSource.file_near()), made at the first ask: a step looks at the ways in near it, not at the world's.
var _entrances_near: Dictionary[int, Dictionary] = {}
var _written: Array[Dictionary] = []
var _written_for: Array = []
var _marked: Array[Dictionary] = []
var _marked_for: Array = []
var _lines_into: Dictionary[String, PackedStringArray] = {}
var _italic: FontVariation = null
var _dragging: bool = false
var _drag_at := Vector2.ZERO
var _right_at := Vector2.ZERO
var _right_down: bool = false
var touchpad_gestures: bool = true
var _hovered_room: String = ""
var _middle_down: bool = false
var _middle_moved: bool = false
var _middle_at := Vector2.ZERO
var _ground := Node2D.new()
var _lines := Node2D.new()
var _behind_ground := Node2D.new()
var _behind_lines := Node2D.new()
var _marks := Marks.new()
var _cache := SubViewport.new()
var _cached := CachedView.new()

class CachedView extends Control:
	var texture: Texture2D = null
	var fade: float = 20.0

	func _init() -> void:
		resized.connect(queue_redraw)

	func _draw() -> void:
		if texture == null or size.x <= 0.0 or size.y <= 0.0:
			return
		if fade <= 0.5:
			draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)
			return
		var fx: float = minf(fade, size.x * 0.5)
		var fy: float = minf(fade, size.y * 0.5)
		var xs: Array[float] = [0.0, fx * 0.25, fx * 0.5, fx * 0.75, fx, size.x]
		var ys: Array[float] = [0.0, size.y - fy, size.y - fy * 0.75, size.y - fy * 0.5, size.y - fy * 0.25, size.y]
		var points := PackedVector2Array()
		var colours := PackedColorArray()
		var uvs := PackedVector2Array()
		for y: float in ys:
			var uy: float = clampf((size.y - y) / fy, 0.0, 1.0) if fy > 0.0 else 1.0
			var py: float = smoothstep(0.0, 1.0, uy)
			for x: float in xs:
				var ux: float = clampf(x / fx, 0.0, 1.0) if fx > 0.0 else 1.0
				var m: float = smoothstep(0.0, 1.0, ux) * py
				points.append(Vector2(x, y))
				colours.append(Color.WHITE * m)
				uvs.append(Vector2(x / size.x, y / size.y))
		var cols: int = xs.size()
		var indices := PackedInt32Array()
		for row: int in range(ys.size() - 1):
			for col: int in range(cols - 1):
				var a: int = row * cols + col
				var b: int = a + 1
				var d: int = a + cols
				var c: int = d + 1
				indices.append_array([a, b, d, b, c, d])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colours, uvs, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())

class TilePart extends Node2D:
	var map: Minimap
	var place: Vector3i
	var lines: bool
	var step: float

	func _draw() -> void:
		map.draw_tile(self, place, lines, step)
		map.mark_stale()

class Marks extends Control:
	func _init() -> void:
		name = "Marks"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var map := get_parent() as Minimap
		if map != null:
			map.draw_marks(self)

func _init() -> void:
	name = "Minimap"
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_ground.name = "Ground"
	_lines.name = "Lines"
	_behind_ground.name = "BehindGround"
	_behind_lines.name = "BehindLines"
	_cache.name = "Cache"
	_cache.transparent_bg = true
	_cache.disable_3d = true
	_cache.gui_disable_input = true
	_cache.size = Vector2i.ONE
	_cache.render_target_update_mode = SubViewport.UPDATE_ONCE
	_cached.name = "Cached"
	_cached.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cached.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cached.texture = _cache.get_texture()
	_cached.fade = 20.0
	var premultiplied := CanvasItemMaterial.new()
	premultiplied.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_cached.material = premultiplied
	for layer: Node2D in [_behind_ground, _behind_lines]:
		layer.modulate = ink(&"map_behind")
		layer.visible = false
		_cache.add_child(layer)
	_cache.add_child(_ground)
	_cache.add_child(_lines)
	add_child(_cache)
	add_child(_cached)
	add_child(_marks)
	mouse_exited.connect(_clear_hover)
	build_frame()
	resize_grip.name = "MinimapResize"
	resize_grip.tooltip_text = "Resize minimap"
	resize_grip.configure(Vector2(-1, 1))
	resize_grip.corner_marker = true
	HudStyle.on_theme(resize_grip, resize_grip.queue_redraw)
	resize_grip.hide()
	add_child(resize_grip)
	resize_grip.drag_started.connect(start_corner_resize)
	resize_grip.resized_to.connect(func(point: Vector2) -> void: drag_corner(point, Vector2(-1, 1)))
	resize_grip.drag_ended.connect(finish_corner_resize)
	left_grip.name = "MinimapResizeLeft"
	left_grip.tooltip_text = "Resize minimap width"
	left_grip.configure(Vector2(-1, 0))
	left_grip.hide()
	add_child(left_grip)
	left_grip.drag_started.connect(start_corner_resize)
	left_grip.resized_to.connect(func(point: Vector2) -> void: drag_corner(point, Vector2(-1, 0)))
	left_grip.drag_ended.connect(finish_corner_resize)
	bottom_grip.name = "MinimapResizeBottom"
	bottom_grip.tooltip_text = "Resize minimap height"
	bottom_grip.configure(Vector2(0, 1))
	bottom_grip.hide()
	add_child(bottom_grip)
	bottom_grip.drag_started.connect(start_corner_resize)
	bottom_grip.resized_to.connect(func(point: Vector2) -> void: drag_corner(point, Vector2(0, 1)))
	bottom_grip.drag_ended.connect(finish_corner_resize)

func corner_rect(screen: Vector2, menu_bottom: float, stats_top: float, left: float) -> Rect2:
	_corner_limit = Vector2(maxf(screen.x - left, 0.0), maxf(stats_top - menu_bottom, 0.0))
	var wanted_y: float = _preferred_size.y if _preferred_size.y > 0.0 else default_side(screen.y)
	var width: float = clampf(wanted_width(screen.y), minf(CORNER_MIN, _corner_limit.x), _corner_limit.x)
	var height: float = clampf(wanted_y, minf(CORNER_MIN, _corner_limit.y), _corner_limit.y)
	return Rect2(screen.x - width, menu_bottom, width, height)

func wanted_width(screen_height: float) -> float:
	return _preferred_size.x if _preferred_size.x > 0.0 else default_side(screen_height)

static func default_side(height: float) -> float:
	return maxf(DEFAULT_MIN, height * CORNER_SHARE)

func start_corner_resize(point: Vector2) -> void:
	_resize_from = point
	_size_from = size
	_resize_changed = false

func drag_corner(point: Vector2, axes: Vector2 = Vector2(-1, 1)) -> void:
	var delta: Vector2 = point - _resize_from
	var wanted := _size_from
	if axes.x != 0.0:
		wanted.x = clampf(roundf(_size_from.x - delta.x), minf(CORNER_MIN, _corner_limit.x), _corner_limit.x)
	if axes.y != 0.0:
		wanted.y = clampf(roundf(_size_from.y + delta.y), minf(CORNER_MIN, _corner_limit.y), _corner_limit.y)
	if wanted.is_equal_approx(size):
		return
	_preferred_size = wanted
	_resize_changed = true
	corner_size_changed.emit()

func finish_corner_resize() -> void:
	if _resize_changed:
		_resize_changed = false
		corner_size_kept.emit()

func corner_settings() -> Dictionary:
	return {CORNER_WIDTH_KEY: _preferred_size.x, CORNER_HEIGHT_KEY: _preferred_size.y, CORNER_SIZE_KEY: _preferred_size.x}

func restore_corner_settings(kept: Dictionary) -> void:
	var legacy: float = TypedRead.num(kept, CORNER_SIZE_KEY, 0.0)
	var fallback: float = maxf(legacy, 0.0) if is_finite(legacy) else 0.0
	var width: float = TypedRead.num(kept, CORNER_WIDTH_KEY, fallback)
	var height: float = TypedRead.num(kept, CORNER_HEIGHT_KEY, fallback)
	_preferred_size = Vector2(maxf(width, 0.0) if is_finite(width) else 0.0, maxf(height, 0.0) if is_finite(height) else 0.0)
	corner_size_changed.emit()

func place_resize_grip() -> void:
	var shown: bool = not large and size.x >= HudStyle.HIT and size.y >= HudStyle.HIT
	resize_grip.visible = shown
	resize_grip.size = Vector2.ONE * HudStyle.HIT
	resize_grip.position = Vector2(0.0, size.y - resize_grip.size.y)
	left_grip.visible = shown
	left_grip.position = Vector2(0.0, 0.0)
	left_grip.size = Vector2(DockGrip.REACH, maxf(size.y - resize_grip.size.y, 0.0))
	bottom_grip.visible = shown
	bottom_grip.position = Vector2(resize_grip.size.x, maxf(size.y - DockGrip.REACH, 0.0))
	bottom_grip.size = Vector2(maxf(size.x - resize_grip.size.x, 0.0), DockGrip.REACH)

func build_frame() -> void:
	frame.name = "Frame"
	frame.visible = false
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_theme_constant_override("separation", 6)
	var ground := PanelContainer.new()
	ground.name = "FrameGround"
	ground.mouse_filter = Control.MOUSE_FILTER_PASS
	HudStyle.window_ground(ground, 6.0)
	frame_place.name = "Place"
	frame_place.clip_text = true
	frame_place.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	frame_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame_place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(frame_place)
	for part: Array in [[find_button, "Find", "Find a room…", func() -> void: find_requested.emit()],
			[recentre_button, "Recentre", "Recenter", recentre],
			[map_button, "MapMenu", "Map ▾", open_frame_menu]]:
		var button: Button = part[0]
		button.name = str(part[1])
		HudStyle.bare_button(button, str(part[2]), HudStyle.SMALL_SIZE)
		HudStyle.hit_floor(button)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(part[3] as Callable)
		frame.add_child(button)
	close_button.name = "Close"
	HudStyle.close_button(close_button)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(func() -> void: close_requested.emit())
	frame.add_child(close_button)
	ground.add_child(frame)
	add_child(ground)

func frame_ground() -> PanelContainer:
	return frame.get_parent() as PanelContainer

func open_frame_menu() -> void:
	room_menu_requested.emit("", map_button.get_global_transform_with_canvas() * Vector2(0.0, map_button.size.y))

func update_frame() -> void:
	var ground: PanelContainer = frame_ground()
	if ground == null:
		return
	ground.visible = large
	frame.visible = large
	if not large:
		return
	frame_place.text = place_words(centre)
	recentre_button.visible = pan != Vector2.ZERO
	ground.position = Vector2.ZERO
	ground.size = Vector2(size.x, 0.0)
	ground.reset_size()
	ground.size.x = size.x

func place_words(id: String) -> String:
	if source == null or not source.has(id):
		return ""
	var named: String = source.name_of(id)
	var zone: String = source.field(id, "area").strip_edges()
	return named if zone.is_empty() else "%s · %s" % [named, zone]

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not _placing:
		_settle = 0.0
		place_tiles()

func _process(delta: float) -> void:
	FrameBudget.begin(&"minimap")
	process_frame_work(delta)
	FrameBudget.end()

class EdgeBatch:
	const HIDDEN: int = 3
	var rows: Dictionary[String, int] = {}
	var positions := PackedInt32Array()
	var states := PackedByteArray()
	var arcs := PackedInt32Array()

	func _init(count: int) -> void:
		positions.resize(3 * count)
		states.resize(4 * count)
		states.fill(HIDDEN)

	func collect(grid: MinimapSource, id: String, ways: MinimapSource.ShownWays) -> Array[int]:
		var row: int = rows[id]
		var at: Vector3i = grid.cell(id)
		positions[row * 3] = at.x
		positions[row * 3 + 1] = at.y
		positions[row * 3 + 2] = at.z
		for index: int in range(4):
			var side: String = BakedRooms.SIDES[index]
			var key: int = 4 * row + index
			if (ways.unknown_sides & (1 << index)) != 0:
				continue
			if (ways.shown_sides & (1 << index)) == 0:
				states[key] = EDGE_WALL
				continue
			states[key] = EDGE_DOOR if "DOOR" in grid.shown_exit(id, side).get("flags", []) else EDGE_OPEN
			for target: String in grid.shown_outgoing(id, side):
				var to: int = rows.get(target, -1)
				if to >= 0:
					arcs.append(key)
					arcs.append(to)
		return []

class Preparation extends RefCounted:
	var grid: MinimapSource
	var everything: bool
	var cells: Dictionary[String, Dictionary] = {}
	var lines_into: Dictionary[String, PackedStringArray] = {}
	var extent: Dictionary[int, Rect2i] = {}
	var progress := Vector2i.ZERO
	var lock := Mutex.new()
	var cancelled: bool = false
	var task: int = -1
	var native_body: Object
	var native_edges: bool = false
	var queued_usec: int
	var started_usec: int
	var finished_usec: int

	func build() -> void:
		started_usec = Time.get_ticks_usec()
		_build_rooms()
		finished_usec = Time.get_ticks_usec()

	func _build_rooms() -> void:
		if grid.overlay != null:
			grid.overlay.claim()
		var ids: Array = grid.room_ids()
		var batch: EdgeBatch
		if native_body != null and native_body.has_method(&"minimap_edges") and not ids.is_empty():
			batch = EdgeBatch.new(ids.size())
			for index: int in ids.size():
				if index % 64 == 0 and _stopped():
					return
				batch.rows[ids[index]] = index
		for index: int in ids.size():
			if index % 64 == 0:
				lock.lock()
				progress = Vector2i(index, ids.size())
				var stop: bool = cancelled
				lock.unlock()
				if stop:
					return
			var id: String = ids[index]
			if grid.shown(id, everything):
				MinimapSource.include_cell(extent, grid.cell(id))
				Minimap.keep_room(cells, lines_into, id, Minimap.room_look(grid, id, everything, batch))
		if batch != null:
			if _stopped():
				return
			var merged: PackedByteArray = Callable(native_body, &"minimap_edges").call(batch.positions, batch.states, batch.arcs)
			native_edges = merged.size() == batch.states.size()
			for index: int in ids.size():
				if index % 64 == 0 and _stopped():
					return
				var id: String = ids[index]
				if not cells.has(id):
					continue
				if native_edges:
					var at: int = index * 4
					var edges: Array[int] = [merged[at], merged[at + 1], merged[at + 2], merged[at + 3]]
					cells[id]["edges"] = edges
				else:
					cells[id]["edges"] = Minimap.room_edges(grid, id, everything, grid.room_ways(id))
		lock.lock()
		progress = Vector2i(ids.size(), ids.size())
		lock.unlock()

	func _stopped() -> bool:
		lock.lock()
		var stop: bool = cancelled
		lock.unlock()
		return stop

	func join() -> Dictionary[String, int]:
		var before: int = Time.get_ticks_usec()
		Workers.wait(task)
		Workers.forget(task)
		return {"queue_usec": started_usec - queued_usec, "worker_wall_usec": finished_usec - started_usec,
			"join_usec": Time.get_ticks_usec() - before, "prepared_rooms": cells.size(), "native_edges": int(native_edges)}

func stop_preparation() -> void:
	if _preparation != null:
		_preparation.lock.lock()
		_preparation.cancelled = true
		_preparation.lock.unlock()
		preparation_times = _preparation.join()
		preparation_times["cancelled"] = 1
		_preparation = null
	_preparing = false

func _exit_tree() -> void:
	stop_preparation()

func prepare_map() -> void:
	_preload_enabled = true
	if _preparation != null:
		return
	_progress = Vector2i.ZERO
	preparation_times.clear()
	if source == null or not source.ready():
		return
	_preparing = true
	FrameBudget.begin(&"x.m.marks")
	source.prepare_marks()
	FrameBudget.end(&"x.m.marks")
	FrameBudget.begin(&"x.m.entrances")
	use_entrances(source.entrances())
	FrameBudget.end(&"x.m.entrances")
	_preparation = Preparation.new()
	FrameBudget.begin(&"x.m.source")
	_preparation.grid = source.preparation_source()
	FrameBudget.end(&"x.m.source")
	_preparation.everything = show_all
	FrameBudget.begin(&"x.m.native")
	_preparation.native_body = BandBodies.native_if_wanted()
	FrameBudget.end(&"x.m.native")
	_preparation.queued_usec = Time.get_ticks_usec()
	FrameBudget.begin(&"x.m.start")
	_preparation.task = Workers.start(_preparation.build, null, false, "Minimap.rooms")
	FrameBudget.end(&"x.m.start")
	set_process(true)

func preparing() -> bool:
	return _preparing

func filling() -> bool:
	return _filling

func preparation_progress() -> Vector2i:
	return _progress

func poll_preparation() -> void:
	if not Workers.is_done(_preparation.task):
		_preparation.lock.lock()
		_progress = _preparation.progress
		_preparation.lock.unlock()
		return
	preparation_times = _preparation.join()
	_progress = _preparation.progress
	_cells = _preparation.cells
	_lines_into = _preparation.lines_into
	_extent = _preparation.extent
	_preparation = null

func process_frame_work(delta: float) -> void:
	if _preparation != null:
		poll_preparation()
	if _filling and (_preparation == null or is_visible_in_tree()):
		make_tiles()
	if _settle > 0.0:
		_settle -= delta
		return
	if not refresh_tiles(REFRESH_TILES) and not _filling and _preparation == null:
		_preparing = false
		set_process(false)

func mark_stale() -> void:
	_cache.render_target_update_mode = SubViewport.UPDATE_ONCE

func layer(which: String) -> Node2D:
	return _cache.get_node_or_null(which) as Node2D

func show_map(map_data: MapCatalogue, visual_data: MapOverlay, candidates: Array[Dictionary] = []) -> void:
	show_source(MinimapSource.new(map_data, visual_data, candidates) if map_data != null else null)

func show_source(grid: MinimapSource) -> void:
	source = grid
	pan = Vector2.ZERO
	invalidate()

func bind_palette(source: HudPalette) -> void:
	palette = source
	palette.changed.connect(restyle)
	restyle()

func restyle() -> void:
	for layer_of: Node2D in [_behind_ground, _behind_lines]:
		layer_of.modulate = ink(&"map_behind")
	_written_for.clear()
	_marked_for.clear()
	forget_tiles()
	place_tiles()
	mark_stale()
	queue_redraw()
	for child: Node in get_children():
		if child is CanvasItem:
			(child as CanvasItem).queue_redraw()

func ink(token: StringName) -> Color:
	return palette.colour(token) if palette != null else HudStyle.ink(self, token)

func use_entrances(ways: Array[Dictionary]) -> void:
	_entrances = ways
	_entrances_near.clear()

func invalidate() -> void:
	FrameBudget.begin(&"x.m.stop")
	stop_preparation()
	FrameBudget.end(&"x.m.stop")
	var cells := _cells
	var lines_into := _lines_into
	_cells = {}
	_lines_into = {}
	if not cells.is_empty():
		Workers.let_go(Workers.start(Minimap._clear.bind(cells, lines_into), CLEARED, false, CLEARED))
	_extent.clear()
	_entrances.clear()
	_entrances_near.clear()
	_written_for.clear()
	_marked_for.clear()
	FrameBudget.begin(&"x.m.tiles")
	forget_tiles()
	place_tiles()
	FrameBudget.end(&"x.m.tiles")
	if _preload_enabled:
		prepare_map()

static func _clear(cells: Dictionary[String, Dictionary], lines_into: Dictionary[String, PackedStringArray]) -> void:
	cells.clear()
	lines_into.clear()

func reveal(ids: Array[String]) -> void:
	if source == null:
		return
	_written_for.clear()
	_marked_for.clear()
	for id: String in ids:
		if not source.has(id):
			continue
		var cell: Vector3i = source.cell(id)
		if not _extent.is_empty() and shows(id):
			MinimapSource.include_cell(_extent, cell)
		var near: Array[Vector3i] = [cell]
		for offset: Vector3i in BakedRooms.OFFSETS:
			near.append(cell + offset)
		for place: Vector3i in near:
			for other: String in source.rooms_at(place):
				_cells.erase(other)
			redraw_tile_of(place)
		for other: String in _lines_into.get(id, PackedStringArray()):
			_cells.erase(other)
			redraw_tile_of(source.cell(other))
	_marks.queue_redraw()
	if _preparation != null:
		stop_preparation()
		prepare_map()

func centre_on(view_id: String, body_id: String) -> void:
	if view_id == centre and body_id == body:
		return
	var redraw: Array[String] = [centre, body, view_id, body_id]
	if view_id != centre:
		pan = Vector2.ZERO
	centre = view_id
	body = body_id
	for id: String in redraw:
		if shares_cell(id):
			redraw_tile_of(source.cell(id))
	place_tiles()

func kept_clear() -> Array[Rect2]:
	var words: Array[Rect2] = []
	if not large:
		words.append(get_global_rect())
	return words

func place(rect: Rect2, open_large: bool, cell: float = 0.0) -> void:
	var mode_changed: bool = open_large != large or not is_equal_approx(cell, large_cell)
	var resized: bool = not size.is_equal_approx(rect.size)
	var moved: bool = not position.is_equal_approx(rect.position)
	if not mode_changed and not resized and not moved:
		return
	_placing = true
	position = rect.position
	size = rect.size
	_placing = false
	if mode_changed:
		set_large(open_large, cell)
	elif resized:
		place_tiles()
	place_resize_grip()

func set_large(on: bool, cell: float = 0.0) -> void:
	if on == large and is_equal_approx(cell, large_cell):
		return
	large = on
	large_cell = cell
	_cached.fade = 0.0 if large else 20.0
	_cached.queue_redraw()
	_settle = 0.0
	place_tiles()

class CompassIndicator extends Control:
	var map: Minimap
	var hovered: bool = false
	signal clicked

	func _init() -> void:
		name = "MinimapCompass"
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "Compass · click to face north"
		mouse_entered.connect(func() -> void:
			hovered = true
			queue_redraw())
		mouse_exited.connect(func() -> void:
			hovered = false
			queue_redraw())

	func feed_event(event: InputEvent) -> void:
		_gui_input(event)

	func _gui_input(event: InputEvent) -> void:
		var button := event as InputEventMouseButton
		if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit()
			if map != null:
				map.compass_clicked.emit()
			accept_event()

	func _draw() -> void:
		if map != null:
			map.draw_compass_dial(self, get_theme_font("font", "Label"), hovered)

var _compass_box: StyleBoxFlat = null

func draw_compass_dial(canvas: CanvasItem, _font: Font, hovered: bool = false) -> void:
	var radius: float = minf(canvas.size.x, canvas.size.y) * 0.5
	if radius < 8.0:
		return
	var middle: Vector2 = canvas.size * 0.5
	if _compass_box == null:
		_compass_box = HudStyle.panel(&"surface_corner", 0.0, false, 0.62)
	canvas.draw_style_box(_compass_box, Rect2(Vector2.ZERO, canvas.size))
	var accent: Color = HudStyle.ink(canvas, &"accent")
	var dim: Color = HudStyle.ink(canvas, &"text_dim")
	var north_ink: Color = HudStyle.ink(canvas, &"danger")
	var ring_ink: Color = accent if hovered else Color(dim, 0.55)
	var ring_r: float = radius - 3.5
	canvas.draw_arc(middle, ring_r, 0.0, TAU, 28, ring_ink, 1.4, true)
	var north := Vector2(-sin(compass_bearing), -cos(compass_bearing))
	var east := Vector2(-north.y, north.x)
	var tip_n: float = ring_r - 1.2
	var tip_s: float = ring_r - 1.8
	var wing: float = 2.4
	canvas.draw_colored_polygon(PackedVector2Array([
		middle + north * tip_n, middle + east * wing, middle - east * wing,
	]), north_ink)
	canvas.draw_colored_polygon(PackedVector2Array([
		middle - north * tip_s, middle - east * wing, middle + east * wing,
	]), Color(dim, 0.75))
	canvas.draw_circle(middle, 1.3, ring_ink)

var compass_indicator: Control
var compass_bearing: float = 0.0
const NEEDLE: float = 9.0
const NEEDLE_LARGE: float = 15.0

func set_compass(bearing: float) -> void:
	if is_nan(bearing) or absf(angle_difference(compass_bearing, bearing)) < 0.004:
		return
	compass_bearing = bearing
	_marks.queue_redraw()
	if compass_indicator != null:
		compass_indicator.queue_redraw()

func needle_axis() -> Array:
	var length: float = NEEDLE_LARGE if large else NEEDLE
	var middle := Vector2(size.x - length - 14.0, length + 14.0)
	var north := Vector2(-sin(compass_bearing), -cos(compass_bearing))
	return [middle, north, length]

func draw_needle(canvas: CanvasItem, font: Font, centre_at: Vector2 = Vector2.INF) -> void:
	var axis: Array = needle_axis()
	var middle: Vector2 = axis[0] if centre_at == Vector2.INF else centre_at
	var north: Vector2 = axis[1]
	var length: float = axis[2]
	var across := Vector2(-north.y, north.x) * length * 0.3
	canvas.draw_circle(middle, length + 3.0, Color(ink(&"surface_corner"), 0.62))
	canvas.draw_arc(middle, length + 3.0, 0.0, TAU, 24, Color(ink(&"map_north"), 0.45), 1.0, true)
	var tip_n: Vector2 = middle + north * length
	var tip_s: Vector2 = middle - north * length
	canvas.draw_colored_polygon(PackedVector2Array([tip_n, middle + across, middle - across]), ink(&"danger"))
	canvas.draw_colored_polygon(PackedVector2Array([tip_s, middle - across, middle + across]), ink(&"map_body"))
	canvas.draw_polyline(PackedVector2Array([tip_n, middle + across, tip_s, middle - across, tip_n]), Color(ink(&"map_rim"), 0.8), 1.0, true)
	var letter: int = 10 if large else 8
	var at: Vector2 = middle + north * (length + (9.0 if large else 7.0))
	var lift: float = (font.get_ascent(letter) - font.get_descent(letter)) * 0.5
	canvas.draw_string_outline(font, at + Vector2(-letter, lift), "N", HORIZONTAL_ALIGNMENT_CENTER, letter * 2, letter, 3, ink(&"map_rim"))
	canvas.draw_string(font, at + Vector2(-letter, lift), "N", HORIZONTAL_ALIGNMENT_CENTER, letter * 2, letter, ink(&"map_north"))

func look_towards(bearing: float) -> void:
	if is_nan(bearing) and is_nan(heading):
		return
	if not is_nan(bearing) and not is_nan(heading) and absf(angle_difference(heading, bearing)) < 0.002:
		return
	heading = bearing
	_marks.queue_redraw()

func pan_by(pixels: Vector2) -> void:
	var step: float = cell_size()
	if step > 0.0:
		set_pan(pan + Vector2(-pixels.x, pixels.y) / step)

func set_pan(cells: Vector2) -> void:
	if source != null and source.has(centre):
		if _extent.is_empty():
			_extent = source.extents(Callable() if show_all else shows)
		var middle: Vector3i = source.cell(centre)
		var level: Rect2i = _extent.get(middle.z, Rect2i(middle.x, middle.y, 1, 1))
		if middle.z != MAIN_LEVEL and _extent.has(MAIN_LEVEL):
			level = level.merge(_extent[MAIN_LEVEL])
		cells.x = clampf(cells.x, float(level.position.x - middle.x), float(level.end.x - 1 - middle.x))
		cells.y = clampf(cells.y, float(level.position.y - middle.y), float(level.end.y - 1 - middle.y))
	if cells == pan:
		return
	pan = cells
	place_tiles()

func recentre() -> void:
	set_pan(Vector2.ZERO)

func zoom() -> float:
	return large_zoom if large else corner_zoom

func zoom_by(factor: float) -> void:
	var next: float = clampf(zoom() * factor, ZOOM_LEAST, ZOOM_MOST)
	if is_equal_approx(next, zoom()):
		return
	if large:
		large_zoom = next
	else:
		corner_zoom = next
	_settle = ZOOM_SETTLE
	set_process(true)
	place_tiles()

func settle_zoom() -> void:
	_settle = 0.0
	refresh_tiles(_tiles.size() + _behind.size())

func refresh_tiles(most: int) -> bool:
	if not in_sight():
		return false
	var step: float = cell_size()
	var middle: Vector2 = focus()
	var here := Vector2(middle.x / TILE, middle.y / TILE)
	var stale: Array[Array] = []
	for cache: Dictionary[Vector3i, Array] in [_tiles, _behind]:
		for place: Vector3i in cache:
			var part: TilePart = cache[place][0]
			if part.visible and not is_equal_approx(part.step, step):
				stale.append([cache, place])
	stale.sort_custom(func(a: Array, b: Array) -> bool:
		var p: Vector3i = a[1]
		var q: Vector3i = b[1]
		return Vector2(p.x, p.y).distance_squared_to(here) < Vector2(q.x, q.y).distance_squared_to(here))
	for entry: Array in stale.slice(0, most):
		var place: Vector3i = entry[1]
		for part: TilePart in entry[0][place]:
			part.step = step
			part.position = tile_corner(place, step)
			part.scale = Vector2.ONE
			part.queue_redraw()
	return stale.size() > most

func focus() -> Vector2:
	var cell: Vector3i = source.cell(centre)
	return Vector2(cell.x, cell.y) + pan

func place_tiles() -> void:
	update_frame()
	_marks.queue_redraw()
	mark_stale()
	var pixels := Vector2i(maxi(1, ceili(size.x)), maxi(1, ceili(size.y)))
	if _cache.size != pixels:
		_cache.size = pixels
	var view_size := Vector2(pixels)
	if _cached.size != view_size:
		_cached.size = view_size
		_cached.queue_redraw()
	var shown: bool = in_sight()
	var level: int = source.cell(centre).z if shown else MAIN_LEVEL
	_ground.visible = shown
	_lines.visible = shown
	_behind_ground.visible = shown and level != MAIN_LEVEL
	_behind_lines.visible = _behind_ground.visible
	_filling = false
	_wanted.clear()
	_wanted_behind.clear()
	if not shown:
		return
	var step: float = cell_size()
	if step <= 0.0:
		return
	var base: float = step / zoom()
	if not is_equal_approx(base, _tile_base):
		forget_tiles()
		_tile_base = base
	var middle: Vector2 = focus()
	var origin: Vector2 = size * 0.5 + Vector2(-middle.x, middle.y) * step
	for layer: Node2D in [_ground, _lines, _behind_ground, _behind_lines]:
		layer.position = origin
	var half: Vector2 = size * 0.5 / step + Vector2.ONE
	var low := Vector2i(floori((middle.x - half.x) / TILE), floori((middle.y - half.y) / TILE))
	var high := Vector2i(floori((middle.x + half.x) / TILE), floori((middle.y + half.y) / TILE))
	for ty: int in range(low.y, high.y + 1):
		for tx: int in range(low.x, high.x + 1):
			_wanted[Vector3i(tx, ty, level)] = true
			if level != MAIN_LEVEL:
				_wanted_behind[Vector3i(tx, ty, MAIN_LEVEL)] = true
	_here = Vector2(middle.x / TILE, middle.y / TILE)
	var stretched: bool = lay_out_tiles(_tiles, _wanted, step)
	stretched = lay_out_tiles(_behind, _wanted_behind, step) or stretched
	let_go_tiles(_tiles, _wanted, _wanted.size() * TILES_KEPT, _here, level)
	let_go_tiles(_behind, _wanted_behind, _wanted.size() * TILES_KEPT, _here, MAIN_LEVEL)
	_filling = _wanted.keys().any(func(place: Vector3i) -> bool: return not _tiles.has(place)) \
		or _wanted_behind.keys().any(func(place: Vector3i) -> bool: return not _behind.has(place))
	if _filling or stretched:
		set_process(true)

func make_tiles() -> void:
	var step: float = cell_size()
	if not in_sight() or step <= 0.0:
		_filling = false
		return
	var missing: Array[Vector3i] = missing_tiles(_tiles, _wanted, _here)
	var missing_behind: Array[Vector3i] = missing_tiles(_behind, _wanted_behind, _here)
	var started: int = Time.get_ticks_usec()
	var made: int = 0
	_looks = 0
	for index: int in range(missing.size() + missing_behind.size()):
		if made >= NEW_TILES:
			break
		var behind: bool = index >= missing.size()
		var place: Vector3i = missing_behind[index - missing.size()] if behind else missing[index]
		if not look_tile(place, started):
			break
		make_tile(place, step, behind)
		made += 1
	_filling = made < missing.size() + missing_behind.size()
	var level: int = source.cell(centre).z
	let_go_tiles(_tiles, _wanted, _wanted.size() * TILES_KEPT, _here, level)
	let_go_tiles(_behind, _wanted_behind, _wanted.size() * TILES_KEPT, _here, MAIN_LEVEL)

func look_tile(place: Vector3i, started: int) -> bool:
	for y: int in range(place.y * TILE, (place.y + 1) * TILE):
		for x: int in range(place.x * TILE, (place.x + 1) * TILE):
			var id: String = drawn(Vector3i(x, y, place.z))
			if id.is_empty() or _cells.has(id):
				continue
			if _looks > 0 and Time.get_ticks_usec() - started > tile_budget_usec:
				return false
			look(id)
			_looks += 1
	return true

static func missing_tiles(cache: Dictionary[Vector3i, Array], wanted: Dictionary[Vector3i, bool], here: Vector2) -> Array[Vector3i]:
	var missing: Array[Vector3i] = []
	for place: Vector3i in wanted:
		if not cache.has(place):
			missing.append(place)
	if missing.size() > NEW_TILES:
		missing.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
			return Vector2(a.x, a.y).distance_squared_to(here) < Vector2(b.x, b.y).distance_squared_to(here))
	return missing

static func lay_out_tiles(cache: Dictionary[Vector3i, Array], wanted: Dictionary[Vector3i, bool], step: float) -> bool:
	var stretched: bool = false
	for place: Vector3i in cache:
		var in_sight: bool = wanted.has(place)
		for part: TilePart in cache[place]:
			part.visible = in_sight
			if not in_sight:
				continue
			var corner: Vector2 = tile_corner(place, step)
			if part.position != corner:
				part.position = corner
			var stretch := Vector2.ONE * (step / part.step)
			if part.scale != stretch:
				part.scale = stretch
			stretched = stretched or not is_equal_approx(part.step, step)
	return stretched

static func let_go_tiles(cache: Dictionary[Vector3i, Array], wanted: Dictionary[Vector3i, bool], kept: int, here: Vector2, level: int) -> void:
	if cache.size() <= kept:
		return
	var spare: Array[Vector3i] = []
	for place: Vector3i in cache:
		if not wanted.has(place):
			spare.append(place)
	spare.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		return absf(a.z - level) * 1000.0 + Vector2(a.x, a.y).distance_to(here) > absf(b.z - level) * 1000.0 + Vector2(b.x, b.y).distance_to(here))
	for place: Vector3i in spare.slice(0, cache.size() - kept):
		for part: Node2D in cache[place]:
			part.queue_free()
		cache.erase(place)

func make_tile(place: Vector3i, step: float, behind: bool = false) -> void:
	var parts: Array = []
	for layer: Node2D in ([_behind_ground, _behind_lines] if behind else [_ground, _lines]):
		var part := TilePart.new()
		part.map = self
		part.place = place
		part.lines = layer == _lines or layer == _behind_lines
		part.step = step
		part.position = tile_corner(place, step)
		layer.add_child(part)
		parts.append(part)
	if behind:
		_behind[place] = parts
	else:
		_tiles[place] = parts

static func tile_corner(place: Vector3i, step: float) -> Vector2:
	return Vector2((place.x * TILE - 0.5) * step, -((place.y + 1) * TILE - 1 + 0.5) * step)

func forget_tiles() -> void:
	mark_stale()
	for cache: Dictionary[Vector3i, Array] in [_tiles, _behind]:
		for place: Vector3i in cache:
			for part: Node2D in cache[place]:
				part.queue_free()
		cache.clear()

func redraw_tile_of(cell: Vector3i) -> void:
	var place := Vector3i(floori(float(cell.x) / TILE), floori(float(cell.y) / TILE), cell.z)
	for part: Node2D in _tiles.get(place, []) + _behind.get(place, []):
		part.queue_redraw()

func tiles() -> Dictionary[Vector3i, Array]:
	return _tiles

func tiles_behind() -> Dictionary[Vector3i, Array]:
	return _behind

func in_sight() -> bool:
	return source != null and source.has(centre)

func shares_cell(id: String) -> bool:
	if source == null or not source.has(id):
		return false
	return source.rooms_at(source.cell(id)).size() > 1

func view_arrow() -> PackedVector2Array:
	if is_nan(heading):
		return PackedVector2Array()
	var box: Rect2 = square(centre)
	if not box.has_area():
		return PackedVector2Array()
	var step: float = cell_size()
	var rim: float = maxf(2.0, step * 0.34) if centre == body else maxf(2.5, step * 0.4)
	var ahead := Vector2(sin(heading), -cos(heading))
	var side := Vector2(-ahead.y, ahead.x)
	var middle: Vector2 = box.get_center()
	var foot: Vector2 = middle + ahead * (rim + 0.5)
	return PackedVector2Array([middle + ahead * rim * 2.2, foot + side * rim * 0.6, foot - side * rim * 0.6])

func square(id: String) -> Rect2:
	if not in_sight() or not source.has(id):
		return Rect2()
	var cell: Vector3i = source.cell(id)
	if cell.z != source.cell(centre).z:
		return Rect2()
	var step: float = cell_size()
	var middle: Vector2 = focus()
	var at: Vector2 = size * 0.5 + Vector2(cell.x - middle.x, middle.y - cell.y) * step
	var box := Rect2(at - Vector2.ONE * step * 0.5, Vector2.ONE * step)
	return box if box.intersects(Rect2(Vector2.ZERO, size)) else Rect2()

func room_at(point: Vector2) -> String:
	if not in_sight() or not Rect2(Vector2.ZERO, size).has_point(point):
		return ""
	var at: Vector2 = focus() + Vector2(point.x - size.x * 0.5, size.y * 0.5 - point.y) / cell_size()
	var level: int = source.cell(centre).z
	var id: String = drawn(Vector3i(roundi(at.x), roundi(at.y), level))
	if id.is_empty() and level != MAIN_LEVEL:
		id = drawn(Vector3i(roundi(at.x), roundi(at.y), MAIN_LEVEL))
	return id

func cell_size() -> float:
	if large and large_cell > 0.0:
		return large_cell * large_zoom
	return minf(size.x, size.y) / float(RADIUS * 2 + 1) * corner_zoom

func reach() -> Vector2i:
	var step: float = cell_size()
	if step <= 0.0:
		return Vector2i(RADIUS, RADIUS)
	return Vector2i(maxi(1, ceili((size.x / step - 1.0) * 0.5 - 0.001)), maxi(1, ceili((size.y / step - 1.0) * 0.5 - 0.001)))

func look(id: String) -> Dictionary:
	if not _cells.has(id):
		keep_room(_cells, _lines_into, id, room_look(source, id, show_all))
	var record: Dictionary = _cells[id]
	if record.has("water"):
		record["colour"] = ink(record["water"])
	return record

static func room_look(grid: MinimapSource, id: String, everything: bool, batch: EdgeBatch = null) -> Dictionary:
	var terrain: String = grid.field(id, "terrain", "FIELD")
	var water: StringName = WATER_TOKENS.get(terrain, &"")
	var colour: Color = grid.ground_colour(id, Vocab.ground_colour(terrain)) if water.is_empty() else Color()
	var roads: Array[bool] = []
	for side: String in BakedRooms.SIDES:
		roads.append(grid.road(id, side))
	var flags: Array = grid.flags(id, "mobflag")
	var ways := grid.room_ways(id)
	return {
		"colour": colour.lightened(0.22),
		"water": water,
		"roads": roads,
		"shop": flags.any(func(flag: Variant) -> bool: return str(flag) in SHOP_FLAGS),
		"guild": flags.any(func(flag: Variant) -> bool: return str(flag) in GUILD_FLAGS),
		"edges": room_edges(grid, id, everything, ways) if batch == null else batch.collect(grid, id, ways),
		"one_way": ways.one_way,
		"links": ways.links,
		"up": ways.up,
		"down": ways.down,
	}

static func keep_room(cells: Dictionary[String, Dictionary], lines_into: Dictionary[String, PackedStringArray], id: String, record: Dictionary) -> void:
	if record["water"] == &"":
		record.erase("water")
	for link: Dictionary in record["links"]:
		if not lines_into.has(link["to"]):
			lines_into[link["to"]] = PackedStringArray()
		if not id in lines_into[link["to"]]:
			lines_into[link["to"]].append(id)
	cells[id] = record

func edges(id: String) -> Array[int]:
	return room_edges(source, id, show_all, source.room_ways(id))

func one_ways(id: String) -> Array[bool]:
	return source.room_ways(id).one_way

static func room_edges(grid: MinimapSource, id: String, everything: bool, ways: MinimapSource.ShownWays) -> Array[int]:
	var result: Array[int] = []
	var cell: Vector3i = grid.cell(id)
	for side: int in range(4):
		if (ways.unknown_sides & (1 << side)) != 0:
			result.append(EDGE_WALL)
			continue
		var open: bool = (ways.shown_sides & (1 << side)) != 0
		var door: bool = open and "DOOR" in grid.shown_exit(id, BakedRooms.SIDES[side]).get("flags", [])
		var back: String = BakedRooms.SIDES[(side + 2) % 4]
		for neighbour: String in grid.rooms_at(cell + BakedRooms.OFFSETS[side]):
			if door:
				break
			if not grid.shown(neighbour, everything):
				continue
			if grid.exit_shown(neighbour, back) and id in grid.shown_outgoing(neighbour, back):
				open = true
				door = "DOOR" in grid.shown_exit(neighbour, back).get("flags", [])
		result.append(EDGE_DOOR if door else (EDGE_OPEN if open else EDGE_WALL))
	return result

func room_strokes(record: Dictionary, cell: Vector3i, half: Vector2, step: float, into: Dictionary) -> void:
	var sides: Array = record["edges"]
	var one_way: Array = record["one_way"]
	for side: int in range(4):
		var towards: Vector3i = BakedRooms.OFFSETS[side]
		var out := Vector2(towards.x, -towards.y)
		var across := Vector2(-out.y, out.x)
		var edge: Vector2 = half + out * step * 0.5
		var shared: bool = side >= 2 and not drawn(cell + towards).is_empty()
		if not shared and sides[side] == EDGE_OPEN:
			into["seams"].append(edge - across * step * 0.5)
			into["seams"].append(edge + across * step * 0.5)
		elif not shared:
			into["walls"].append(edge - across * step * 0.5)
			into["walls"].append(edge + across * step * 0.5)
			if sides[side] == EDGE_DOOR:
				into["ticks"].append(edge - out * step * 0.2)
				into["ticks"].append(edge + out * step * 0.2)
		if one_way[side]:
			into["stems"].append(half + out * step * 0.08)
			into["stems"].append(half + out * step * 0.26)
			into["arrows"].append(PackedVector2Array([half + out * step * 0.5,
				half + out * step * 0.22 + across * step * 0.15, half + out * step * 0.22 - across * step * 0.15]))
	for link: Dictionary in record.get("links", []):
		link_strokes(link, cell, half, step, into)

static func link_end(side: String, half: Vector2, step: float) -> Array:
	if side == "up" or side == "down":
		var at: Vector2 = sign_centre(side, half, step)
		return [at, (at - half).normalized()]
	var towards: Vector3i = BakedRooms.OFFSETS[BakedRooms.SIDES.find(side)]
	var out := Vector2(towards.x, -towards.y)
	return [half + out * step * 0.5, out]

func link_strokes(link: Dictionary, cell: Vector3i, half: Vector2, step: float, into: Dictionary) -> void:
	var start: Array = link_end(link["side"], half, step)
	var from: Vector2 = start[0]
	var out: Vector2 = start[1]
	if link["level"]:
		var tip: Vector2 = from + out * step * 0.45
		into["stubs"].append(from)
		into["stubs"].append(tip)
		into["stub_dots"].append(tip)
		return
	if not shows(link["to"]):
		return
	var there: Vector3i = source.cell(link["to"])
	var far: Vector2 = half + Vector2(there.x - cell.x, cell.y - there.y) * step
	var finish: Array = link_end(link["back"], far, step)
	var to: Vector2 = finish[0]
	var bend: float = step * 0.25
	var points := PackedVector2Array([from, from + out * bend, to + (finish[1] as Vector2) * bend, to])
	if link["side"] == "up" or link["side"] == "down":
		points = PackedVector2Array([from, to])
	for i: int in range(points.size() - 1):
		into["links"].append(points[i])
		into["links"].append(points[i + 1])
	if link["one_way"]:
		var last: Vector2 = points[points.size() - 2]
		var ahead: Vector2 = (to - last).normalized()
		var across := Vector2(-ahead.y, ahead.x)
		into["link_arrows"].append(PackedVector2Array([to, to - ahead * step * 0.28 + across * step * 0.15,
			to - ahead * step * 0.28 - across * step * 0.15]))

static func no_strokes() -> Dictionary:
	var arrows: Array[PackedVector2Array] = []
	var link_arrows: Array[PackedVector2Array] = []
	return {"walls": PackedVector2Array(), "seams": PackedVector2Array(), "ticks": PackedVector2Array(),
		"stems": PackedVector2Array(), "arrows": arrows, "links": PackedVector2Array(), "link_arrows": link_arrows,
		"stubs": PackedVector2Array(), "stub_dots": PackedVector2Array()}

func strokes() -> Dictionary:
	var result: Dictionary = no_strokes()
	if not in_sight():
		return result
	var step: float = cell_size()
	var middle: Vector2 = focus()
	var level: int = source.cell(centre).z
	var half: Vector2 = size * 0.5 / step
	for y: int in range(floori(middle.y - half.y), ceili(middle.y + half.y) + 1):
		for x: int in range(floori(middle.x - half.x), ceili(middle.x + half.x) + 1):
			var cell := Vector3i(x, y, level)
			var id: String = drawn(cell)
			if id.is_empty():
				continue
			var at: Vector2 = size * 0.5 + Vector2(x - middle.x, middle.y - y) * step
			if Rect2(at - Vector2.ONE * step * 0.5, Vector2.ONE * step).intersects(Rect2(Vector2.ZERO, size)):
				room_strokes(look(id), cell, at, step, result)
	return result

func shows(id: String) -> bool:
	return source != null and source.shown(id, show_all)

func drawn(cell: Vector3i) -> String:
	var here: Array = source.rooms_at(cell)
	here = here.filter(shows)
	if here.is_empty():
		return ""
	if centre in here:
		return centre
	if body in here:
		return body
	return str(here[0])


func _draw() -> void:
	if large:
		draw_rect(Rect2(Vector2.ZERO, size), ink(&"map_ground"))

func draw_tile(canvas: CanvasItem, place: Vector3i, lines: bool, step: float) -> void:
	if source == null:
		return
	var west: int = place.x * TILE
	var north: int = (place.y + 1) * TILE - 1
	var marks: Dictionary = no_strokes()
	var signs: Array[Array] = []
	for y: int in range(north, north - TILE, -1):
		for x: int in range(west, west + TILE):
			var cell := Vector3i(x, y, place.z)
			var id: String = drawn(cell)
			if id.is_empty():
				continue
			var box := Rect2(Vector2(x - west, north - y) * step, Vector2.ONE * step)
			var half: Vector2 = box.get_center()
			var record: Dictionary = look(id)
			if lines:
				room_strokes(record, cell, half, step, marks)
				if record["up"] or record["down"] or not initial(record).is_empty():
					signs.append([half, record])
				continue
			canvas.draw_rect(box, record["colour"])
			var roads: Array = record["roads"]
			for side: int in range(4):
				if not roads[side]:
					continue
				var towards: Vector3i = BakedRooms.OFFSETS[side]
				canvas.draw_line(half, half + Vector2(towards.x, -towards.y) * step * 0.5, ink(&"map_road"), maxf(1.0, step * 0.22))
	if not lines:
		return
	var thin: float = maxf(1.5, step * 0.13)
	var fine: float = maxf(1.0, step * 0.08)
	var line_ink: Color = exit_line_ink()
	if not marks["links"].is_empty():
		canvas.draw_multiline(marks["links"], line_ink, fine, true)
	for arrow: PackedVector2Array in marks["link_arrows"]:
		canvas.draw_colored_polygon(arrow, Color(ink(&"map_one_way"), 1.0))
	if not marks["stubs"].is_empty():
		canvas.draw_multiline(marks["stubs"], line_ink, fine, true)
	for dot: Vector2 in marks["stub_dots"]:
		canvas.draw_circle(dot, maxf(1.5, step * 0.09), line_ink)
	if not marks["seams"].is_empty():
		canvas.draw_multiline(marks["seams"], ink(&"map_seam"), 1.0)
	if not marks["walls"].is_empty():
		canvas.draw_multiline(marks["walls"], ink(&"map_wall"), thin)
	if not marks["ticks"].is_empty():
		canvas.draw_multiline(marks["ticks"], ink(&"map_wall"), thin)
	if not marks["stems"].is_empty():
		canvas.draw_multiline(marks["stems"], ink(&"map_one_way"), thin)
	for arrow: PackedVector2Array in marks["arrows"]:
		canvas.draw_colored_polygon(arrow, ink(&"map_one_way"))
	var font: Font = get_theme_default_font()
	var ring: float = maxf(2.5, step * 0.16)
	var pen: float = maxf(1.0, step * 0.07)
	var letter: int = maxi(8, roundi(step * 0.55))
	for sign: Array in signs:
		var half: Vector2 = sign[0]
		var record: Dictionary = sign[1]
		if record["up"]:
			var up: Vector2 = sign_centre("up", half, step)
			canvas.draw_arc(up, ring, 0.0, TAU, 16, ink(&"map_wall"), pen, true)
			canvas.draw_circle(up, maxf(0.9, ring * 0.32), ink(&"map_wall"))
		if record["down"]:
			var down: Vector2 = sign_centre("down", half, step)
			var reach_of: float = ring * 0.7
			canvas.draw_arc(down, ring, 0.0, TAU, 16, ink(&"map_wall"), pen, true)
			canvas.draw_line(down - Vector2(reach_of, reach_of), down + Vector2(reach_of, reach_of), ink(&"map_wall"), pen, true)
			canvas.draw_line(down + Vector2(-reach_of, reach_of), down + Vector2(reach_of, -reach_of), ink(&"map_wall"), pen, true)
		var text: String = initial(record)
		if not text.is_empty():
			var baseline := Vector2(half.x - step * 0.5, half.y + (font.get_ascent(letter) - font.get_descent(letter)) * 0.5)
			canvas.draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, step, letter, 2, ink(&"map_rim"))
			canvas.draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, step, letter, ink(&"map_shop") if record["shop"] else ink(&"map_guild"))

static func sign_centre(way: String, half: Vector2, step: float) -> Vector2:
	return half + (Vector2(0.29, -0.29) if way == "up" else Vector2(-0.29, 0.29)) * step

static func initial(record: Dictionary) -> String:
	return "S" if record.get("shop", false) else ("G" if record.get("guild", false) else "")

func draw_marks(canvas: CanvasItem) -> void:
	if in_sight():
		var step: float = cell_size()
		var font: Font = get_theme_default_font()
		var type: int = name_size()
		var marks: Array[Dictionary] = group_marks()
		var labels: Array[Dictionary] = group_labels_in_sight(marks, font, type)
		draw_entrances(canvas)
		for entry: Dictionary in names_in_sight():
			var box: Rect2 = entry["box"]
			if labels.any(func(label: Dictionary) -> bool: return (label["box"] as Rect2).intersects(box)):
				continue
			var style: StringName = entry["style"]
			var letter: int = name_type(style)
			var baseline := Vector2(box.position.x, box.get_center().y + (font.get_ascent(letter) - font.get_descent(letter)) * 0.5)
			canvas.draw_string_outline(font, baseline, entry["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, letter, name_rim(style), ink(&"map_rim"))
			canvas.draw_string(font, baseline, entry["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, letter, name_ink(style))
		draw_map_marks(canvas, font, labels)
		draw_group(canvas, font, type, marks, labels)
		draw_track_marks(canvas)
		if not _hovered_room.is_empty() and _hovered_room != body:
			var hover_box: Rect2 = square(_hovered_room)
			if hover_box.has_area():
				canvas.draw_rect(hover_box.grow(1.0), Color(ink(&"focus"), 0.85), false, 1.5)
		var body_box: Rect2 = square(body)
		if body_box.has_area():
			canvas.draw_circle(body_box.get_center(), maxf(2.0, step * 0.34), ink(&"map_body"))
			canvas.draw_arc(body_box.get_center(), maxf(2.0, step * 0.34), 0.0, TAU, 16, Color(0, 0, 0, 0.9), 1.5, true)
		var ghost_box: Rect2 = square(centre) if body != centre else Rect2()
		if ghost_box.has_area():
			canvas.draw_arc(ghost_box.get_center(), maxf(2.5, step * 0.4), 0.0, TAU, 16, ink(&"map_ghost"), 2.0, true)
		var arrow: PackedVector2Array = view_arrow()
		if not arrow.is_empty():
			var rim: PackedVector2Array = arrow.duplicate()
			rim.append(arrow[0])
			canvas.draw_polyline(rim, Color(0, 0, 0, 0.9), 2.0, true)
			canvas.draw_colored_polygon(arrow, ink(&"map_body") if centre == body else ink(&"map_ghost"))
		if large:
			draw_needle(canvas, font)
	if large:
		canvas.draw_rect(Rect2(Vector2.ZERO, size), ink(&"outline"), false, 1.0)


const GROUP_DOT: float = 0.30
const GROUP_FOLLOWER: float = 0.20
const GROUP_DOT_LEAST: float = 3.0
const GROUP_FOLLOWER_LEAST: float = 2.0
const GROUP_FAN: float = 0.36
const GROUP_OTHER_LEVEL: float = 0.8
const GROUP_NAME_LONGEST: int = 9
const GROUP_ARROW: float = 0.75
const GROUP_ARROW_LEAST: float = 9.0
const GROUP_ARROW_MOST: float = 16.0
const GROUP_RIM := Color(0.0, 0.0, 0.0, 0.9)
const GROUP_LEADER: float = 1.25
const GROUP_LEADER_RING: float = 2.5

func show_group(members: Array[Dictionary], own: int = 0) -> bool:
	if own == group_own and members == group_members:
		return false
	group_members = members.duplicate(true)
	group_own = own
	group_changes += 1
	_marks.queue_redraw()
	return true

func show_tracks(data: Dictionary) -> bool:
	if data == track_data:
		return false
	track_data = data.duplicate(true)
	_marks.queue_redraw()
	return true

static func track_marks_for(data: Dictionary, view: Dictionary, cell_of: Callable, room_shown: Callable, colours: Dictionary = {}) -> Dictionary:
	return MinimapTracks.marks_for(data, view, cell_of, room_shown, colours)

func draw_track_marks(canvas: CanvasItem) -> void:
	if track_data.is_empty() or not in_sight():
		return
	var view: Dictionary = {"size": size, "step": cell_size(), "middle": focus(), "level": source.cell(centre).z}
	var colours: Dictionary = {
		"plain": ink(MinimapTracks.PLAIN_TOKEN),
		"bloody": ink(MinimapTracks.BLOODY_TOKEN),
		"trail_gold": ink(MinimapTracks.TRAIL_GOLD_TOKEN),
		"trail_bloody": ink(MinimapTracks.TRAIL_BLOODY_TOKEN),
		"rim": ink(MinimapTracks.RIM_TOKEN),
	}
	MinimapTracks.draw(canvas, track_marks_for(track_data, view, source.cell, shows, colours), colours)

func place_of(mapid: int) -> Dictionary:
	if source == null:
		return {}
	var room: String = source.room_of_server(mapid)
	if room.is_empty():
		return {}
	return {"cell": source.cell(room), "known": shows(room)}

func group_marks() -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if group_members.is_empty() or not in_sight():
		return none
	var view: Dictionary = {"size": size, "step": cell_size(), "middle": focus(), "level": source.cell(centre).z,
		"own": group_own}
	if source.has(body):
		view["body"] = source.cell(body)
	return group_marks_for(group_members, view, group_place if group_place.is_valid() else place_of)

static func group_marks_for(members: Array[Dictionary], view: Dictionary, place: Callable) -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	var extent: Vector2 = view["size"]
	var step: float = view["step"]
	var middle: Vector2 = view["middle"]
	var level: int = view["level"]
	var own: int = int(view.get("own", 0))
	var by_cell: Dictionary[Vector3i, Array] = {}
	for member: Dictionary in members:
		var mapid: int = int(member.get("mapid", 0))
		if mapid <= 0 or (own > 0 and mapid == own):
			continue
		var where: Dictionary = place.call(mapid)
		if where.is_empty() or not bool(where.get("known", true)):
			continue
		var cell: Vector3i = where["cell"]
		if view.get("body") is Vector3i and cell == view["body"]:
			continue
		if not by_cell.has(cell):
			by_cell[cell] = []
		by_cell[cell].append(member)
	var frame := Rect2(Vector2.ZERO, extent)
	for cell: Vector3i in by_cell:
		var here: Array = by_cell[cell]
		var at: Vector2 = extent * 0.5 + Vector2(cell.x - middle.x, middle.y - cell.y) * step
		var above: int = signi(cell.z - level)
		var mark: Dictionary = {"at": at, "cell": cell, "level": above, "ids": [], "names": []}
		for member: Dictionary in here:
			var text: String = str(member.get("name", ""))
			if text.length() > GROUP_NAME_LONGEST:
				text = text.left(GROUP_NAME_LONGEST - 1).strip_edges() + "…"
			mark["ids"].append(int(member.get("id", 0)))
			mark["names"].append({"text": text, "colour": member.get("colour", HudStyle.fade(1.0))})
		if frame.grow(-step * 0.3).has_point(at):
			var dots: Array[Dictionary] = []
			for index: int in range(here.size()):
				var member: Dictionary = here[index]
				var follower: bool = bool(member.get("follower", false))
				var radius: float = maxf(GROUP_FOLLOWER_LEAST, step * GROUP_FOLLOWER) if follower else maxf(GROUP_DOT_LEAST, step * GROUP_DOT)
				var leads: bool = bool(member.get("leader", false))
				dots.append({"id": int(member.get("id", 0)),
					"radius": radius * (GROUP_OTHER_LEVEL if above != 0 else 1.0) * (GROUP_LEADER if leads else 1.0),
					"at": at + Vector2((index - (here.size() - 1) * 0.5) * step * GROUP_FAN, 0.0),
					"colour": member.get("colour", HudStyle.fade(1.0)), "follower": follower, "leader": leads})
			mark["kind"] = "dot"
			mark["dots"] = dots
			mark["label"] = "left" if at.x < extent.x * 0.5 else "right"
		else:
			var length: float = clampf(step * GROUP_ARROW, GROUP_ARROW_LEAST, GROUP_ARROW_MOST)
			var towards: Vector2 = (at - extent * 0.5).normalized()
			var half: Vector2 = extent * 0.5 - Vector2.ONE * (length * 0.5 + 3.0)
			var along_x: float = half.x / absf(towards.x) if not is_zero_approx(towards.x) else INF
			var along_y: float = half.y / absf(towards.y) if not is_zero_approx(towards.y) else INF
			var point: Vector2 = extent * 0.5 + towards * minf(along_x, along_y)
			var across := Vector2(-towards.y, towards.x) * length * 0.45
			mark["kind"] = "arrow"
			mark["at"] = point
			mark["towards"] = towards
			if along_x <= along_y:
				mark["side"] = "east" if towards.x > 0.0 else "west"
			else:
				mark["side"] = "south" if towards.y > 0.0 else "north"
			mark["points"] = PackedVector2Array([point + towards * length * 0.5, point - towards * length * 0.5 + across,
				point - towards * length * 0.5 - across])
			mark["colour"] = (here[0] as Dictionary).get("colour", HudStyle.fade(1.0))
		marks.append(mark)
	return marks

static func group_labels(marks: Array[Dictionary], frame: Rect2, line: float, width_of: Callable) -> Array[Dictionary]:
	var labels: Array[Dictionary] = []
	for mark: Dictionary in marks:
		var names: Array = mark["names"]
		var widest: float = 0.0
		for entry: Dictionary in names:
			widest = maxf(widest, float(width_of.call(entry["text"])))
		var block := Vector2(widest, line * names.size())
		var at: Vector2 = mark["at"]
		var corner: Vector2
		var right_aligned: bool = false
		if mark["kind"] == "dot":
			var dots: Array = mark["dots"]
			var low: float = (dots[0]["at"] as Vector2).x - float(dots[0]["radius"]) - 3.0
			var high: float = (dots[dots.size() - 1]["at"] as Vector2).x + float(dots[dots.size() - 1]["radius"]) + 3.0
			right_aligned = mark["label"] == "left"
			if right_aligned and low - block.x < frame.position.x:
				right_aligned = false
			elif not right_aligned and high + block.x > frame.end.x:
				right_aligned = true
			corner = Vector2(low - block.x if right_aligned else high, at.y - block.y * 0.5)
		else:
			var points: PackedVector2Array = mark["points"]
			var reach: Rect2 = Rect2(points[0], Vector2.ZERO).expand(points[1]).expand(points[2])
			match str(mark["side"]):
				"east":
					right_aligned = true
					corner = Vector2(reach.position.x - 3.0 - block.x, at.y - block.y * 0.5)
				"west":
					corner = Vector2(reach.end.x + 3.0, at.y - block.y * 0.5)
				"north":
					corner = Vector2(at.x - block.x * 0.5, reach.end.y + 1.0)
				_:
					corner = Vector2(at.x - block.x * 0.5, reach.position.y - 1.0 - block.y)
		corner.x = clampf(corner.x, frame.position.x + 2.0, maxf(frame.position.x + 2.0, frame.end.x - 2.0 - block.x))
		corner.y = clampf(corner.y, frame.position.y + 2.0, maxf(frame.position.y + 2.0, frame.end.y - 2.0 - block.y))
		var box := Rect2(corner, block)
		for attempt: int in range(1, 9):
			if not labels.any(func(other: Dictionary) -> bool: return (other["box"] as Rect2).intersects(box)):
				break
			var shift: float = line * floorf((attempt + 1) * 0.5) * (1.0 if attempt % 2 == 1 else -1.0)
			box.position.y = clampf(corner.y + shift, frame.position.y + 2.0, maxf(frame.position.y + 2.0, frame.end.y - 2.0 - block.y))
		for index: int in range(names.size()):
			var entry: Dictionary = names[index]
			var width: float = float(width_of.call(entry["text"]))
			labels.append({"text": entry["text"], "colour": entry["colour"],
				"box": Rect2(box.position.x + (block.x - width if right_aligned else 0.0), box.position.y + line * index, width, line)})
	return labels

func group_labels_in_sight(marks: Array[Dictionary], font: Font, type: int) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if marks.is_empty():
		return none
	var width_of: Callable = func(text: String) -> float: return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x
	return group_labels(marks, Rect2(Vector2.ZERO, size), type + 2.0, width_of)

func draw_group(canvas: CanvasItem, font: Font, type: int, marks: Array[Dictionary], labels: Array[Dictionary]) -> void:
	if marks.is_empty():
		return
	var step: float = cell_size()
	for mark: Dictionary in marks:
		if mark["kind"] == "arrow":
			var points: PackedVector2Array = mark["points"]
			var rim: PackedVector2Array = points.duplicate()
			rim.append(points[0])
			canvas.draw_colored_polygon(points, mark["colour"])
			canvas.draw_polyline(rim, GROUP_RIM, 1.5, true)
			continue
		for dot: Dictionary in mark["dots"]:
			var at: Vector2 = dot["at"]
			var radius: float = dot["radius"]
			if int(mark["level"]) != 0:
				var way: float = -1.0 if int(mark["level"]) > 0 else 1.0
				var tall: float = maxf(3.5, step * 0.24)
				var foot: Vector2 = at + Vector2(0.0, way * (radius + 1.5))
				var sign: PackedVector2Array = [foot + Vector2(0.0, way * tall), foot + Vector2(tall * 0.75, 0.0), foot - Vector2(tall * 0.75, 0.0)]
				var sign_rim: PackedVector2Array = sign.duplicate()
				sign_rim.append(sign[0])
				canvas.draw_colored_polygon(sign, dot["colour"])
				canvas.draw_polyline(sign_rim, GROUP_RIM, 1.0, true)
			canvas.draw_circle(at, radius, dot["colour"])
			canvas.draw_arc(at, radius, 0.0, TAU, 16, GROUP_RIM, 1.2, true)
			if bool(dot.get("leader", false)):
				canvas.draw_arc(at, radius + GROUP_LEADER_RING, 0.0, TAU, 24, ink(&"map_leader"), 1.0, true)
	for label: Dictionary in labels:
		var box: Rect2 = label["box"]
		var baseline := Vector2(box.position.x, box.get_center().y + (font.get_ascent(type) - font.get_descent(type)) * 0.5)
		canvas.draw_string_outline(font, baseline, label["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, type, 4, GROUP_RIM)
		canvas.draw_string(font, baseline, label["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, type, (label["colour"] as Color).lightened(0.3))


func name_size() -> int:
	return 11 if large else 9

func name_type(style: StringName) -> int:
	match style:
		&"region":
			return name_size() + 3
		&"notable":
			return name_size() - 1
	return name_size()

func name_ink(style: StringName) -> Color:
	var base: Color = ink(&"map_name")
	match style:
		&"region":
			return Color(base.lightened(0.45), 1.0)
		&"notable":
			return Color(base.lerp(NOTABLE_TINT, 0.55), base.a * 0.9)
	return base

static func name_rim(style: StringName) -> int:
	return 5 if style == &"region" else 3

const NOTABLE_TINT := Color(0.80, 0.87, 0.93)

const ENTRANCE_INK := Color(0.98, 0.80, 0.36, 0.95)

func entrances_in_sight() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	var step: float = cell_size()
	if not in_sight() or step < PlaceLabels.ENTRANCE_LEAST_CELL:
		return drawn
	if _entrances.is_empty() and not _preload_enabled:
		use_entrances(source.entrances())
	var level: int = source.cell(centre).z
	var half: float = step * 0.5
	if _entrances_near.is_empty():
		for index: int in _entrances.size():
			var on: int = int(_entrances[index]["level"])
			if not _entrances_near.has(on):
				_entrances_near[on] = {}
			var at: Vector3i = source.cell(_entrances[index]["room"])
			MinimapSource.file_near(_entrances_near[on], index, Rect2(at.x, at.y, 0.0, 0.0))
	for entrance: Dictionary in MinimapSource.listed_near(_entrances, _entrances_near.get(level, {}), cells_in_sight()):
		if not PlaceLabels.entrance_shown(entrance, shows, space_shown):
			continue
		var box: Rect2 = square(entrance["room"])
		if not box.has_area():
			continue
		var towards: Vector2 = {"north": Vector2.UP, "east": Vector2.RIGHT, "south": Vector2.DOWN, "west": Vector2.LEFT}[entrance["dir"]]
		var across := Vector2(-towards.y, towards.x)
		var tip: Vector2 = box.get_center() + towards * half * 1.05
		var long: float = maxf(5.0, step * 0.42)
		var points := PackedVector2Array([tip, tip - towards * long + across * long * 0.7, tip - towards * long - across * long * 0.7])
		drawn.append({"room": entrance["room"], "dir": entrance["dir"], "points": points})
	return drawn

func draw_entrances(canvas: CanvasItem) -> void:
	for arrow: Dictionary in entrances_in_sight():
		var points: PackedVector2Array = arrow["points"]
		var rim: PackedVector2Array = points.duplicate()
		rim.append(points[0])
		canvas.draw_colored_polygon(points, ENTRANCE_INK)
		canvas.draw_polyline(rim, Color(0, 0, 0, 0.9), 1.2, true)

func places() -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	return source.places() if source != null else none

func space_shown(id: StringName) -> bool:
	return source != null and source.space_shown(id, show_all)

## The part of the map the minimap shows, in cells, and two more all round: a line is drawn until it is a cell outside.
func cells_in_sight() -> Rect2:
	var middle: Vector2 = focus()
	var half: Vector2 = size * 0.5 / cell_size()
	return Rect2(middle - half, half * 2.0).grow(2.0)

func names_in_sight() -> Array[Dictionary]:
	var written: Array[Dictionary] = []
	if not in_sight():
		return written
	var step: float = cell_size()
	var middle: Vector2 = focus()
	var key: Array = [middle, size, step, source.cell(centre).z]
	if _written_for == key:
		return _written
	var font: Font = get_theme_default_font()
	var frame := Rect2(Vector2.ZERO, size)
	var taken: Array[Rect2] = [Rect2(size.x * 0.5 - 8.0, 0.0, 16.0, 16.0)]
	var project: Callable = func(cand: Dictionary) -> Vector2:
		var cell: Vector2 = cand["cell"]
		return size * 0.5 + Vector2(cell.x - middle.x, middle.y - cell.y) * step
	var measure: Callable = func(text: String, style: StringName) -> Vector2:
		var letter: int = name_type(style)
		return Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letter).x, letter * 1.2)
	for entry: Dictionary in PlaceLabels.choose(source.places_near(key[3], cells_in_sight()), key[3], PlaceLabels.visible_tiers(&"minimap", step),
			shows, space_shown, project, frame, measure, taken):
		written.append({"text": entry["text"], "box": entry["box"], "style": entry["style"]})
	_written = written
	_written_for = key
	return written


func mark_shown(at: Vector2, level: int) -> bool:
	if show_all:
		return true
	var middle := Vector2i(roundi(at.x), roundi(at.y))
	for y: int in range(middle.y - MARK_REACH, middle.y + MARK_REACH + 1):
		for x: int in range(middle.x - MARK_REACH, middle.x + MARK_REACH + 1):
			if not drawn(Vector3i(x, y, level)).is_empty():
				return true
	return false

func writes_class(kind: String) -> bool:
	if not large and not kind in CORNER_MARK_CLASSES:
		return false
	return cell_size() >= float(MARK_LEAST_CELL.get(kind, 14.0))

func mark_size() -> int:
	return name_size() - 1

func marks_in_sight(taken: Array[Rect2] = []) -> Array[Dictionary]:
	var written: Array[Dictionary] = []
	if not in_sight():
		return written
	var step: float = cell_size()
	var middle: Vector2 = focus()
	var level: int = source.cell(centre).z
	var key: Array = [middle, size, step, level, large, taken]
	if _marked_for == key:
		return _marked
	var font: Font = get_theme_default_font()
	var frame := Rect2(Vector2.ZERO, size)
	var type: int = mark_size()
	var boxes: Array[Rect2] = taken.duplicate()
	for entry: Dictionary in names_in_sight():
		boxes.append(entry["box"])
	for mark: Dictionary in source.marks_near(level, cells_in_sight()):
		var at: Vector2 = mark["at"]
		var to: Vector2 = mark["to"]
		var here: Vector2 = size * 0.5 + Vector2(at.x - middle.x, middle.y - at.y) * step
		var there: Vector2 = size * 0.5 + Vector2(to.x - middle.x, middle.y - to.y) * step
		var kind: String = mark["class"]
		if mark["type"] == "TEXT":
			var text: String = str(mark["text"]).strip_edges()
			if text.is_empty() or not writes_class(kind) or not frame.has_point(here) or not mark_shown(at, level):
				continue
			var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x
			var box := Rect2(here + Vector2(0.0, -type * 1.2), Vector2(width + 4.0, type * 1.3))
			if boxes.any(func(other: Rect2) -> bool: return other.grow(1.0).intersects(box)):
				continue
			boxes.append(box)
			written.append({"type": "TEXT", "class": kind, "text": text, "angle": mark["angle"], "at": here, "to": here,
				"box": box, "size": type})
		elif mark["type"] == "LINE" or mark["type"] == "ARROW":
			if not Rect2(here, Vector2.ZERO).expand(there).grow(step).intersects(frame):
				continue
			if not mark_shown(at, level) and not mark_shown(to, level):
				continue
			written.append({"type": mark["type"], "class": kind, "text": "", "angle": 0.0, "at": here, "to": there})
	_marked = written
	_marked_for = key
	return written

func exit_line_ink() -> Color:
	return Color(ink(&"map_exit_line"), 1.0)

func mark_colour(mark: Dictionary) -> Color:
	var plain: StringName = &"map_mark_plain" if mark["type"] == "TEXT" else &"map_mark_line"
	return ink(MARK_TOKENS.get(str(mark["class"]), plain))

func mark_font(font: Font, kind: String) -> Font:
	if kind != "ACTION":
		return font
	if _italic == null or _italic.base_font != font:
		_italic = FontVariation.new()
		_italic.base_font = font
		_italic.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.22, 1.0), Vector2.ZERO)
	return _italic

func draw_map_marks(canvas: CanvasItem, font: Font, labels: Array[Dictionary]) -> void:
	var taken: Array[Rect2] = []
	for label: Dictionary in labels:
		taken.append(label["box"])
	var marks: Array[Dictionary] = marks_in_sight(taken)
	if marks.is_empty():
		return
	var step: float = cell_size()
	var pen: float = maxf(1.0, step * 0.1)
	for mark: Dictionary in marks:
		if mark["type"] == "TEXT":
			continue
		var colour: Color = Color(mark_colour(mark), maxf(MARK_ALPHA, 0.8))
		var here: Vector2 = mark["at"]
		var there: Vector2 = mark["to"]
		canvas.draw_line(here, there, colour, pen, true)
		if mark["type"] == "ARROW" and here.distance_to(there) > 1.0:
			var ahead: Vector2 = (there - here).normalized()
			var across := Vector2(-ahead.y, ahead.x)
			var head: float = maxf(4.0, step * 0.25)
			canvas.draw_colored_polygon(PackedVector2Array([there, there - ahead * head + across * head * 0.5,
				there - ahead * head - across * head * 0.5]), colour)
	for mark: Dictionary in marks:
		if mark["type"] != "TEXT":
			continue
		var box: Rect2 = mark["box"]
		var here: Vector2 = mark["at"]
		var type: int = mark["size"]
		var ground: Color = Color(mark_colour(mark), MARK_ALPHA)
		var ink_of: Color = ink(&"map_rim") if mark_colour(mark).get_luminance() > 0.5 else ink(&"map_body")
		var face: Font = mark_font(font, mark["class"])
		var turn: float = -deg_to_rad(float(mark["angle"]))
		canvas.draw_set_transform(here, turn)
		var local := Rect2(box.position - here, box.size)
		canvas.draw_rect(local, ground)
		var baseline := Vector2(local.position.x + 2.0, local.get_center().y + (face.get_ascent(type) - face.get_descent(type)) * 0.5)
		canvas.draw_string(face, baseline, mark["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, type, ink_of)
		if mark["class"] == "LOCALITY":
			canvas.draw_line(baseline + Vector2(0.0, 1.5), baseline + Vector2(local.size.x - 4.0, 1.5), ink_of, 1.0)
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func _get_tooltip(at_position: Vector2) -> String:
	var step: float = cell_size()
	var id: String = room_at(at_position)
	if not in_sight() or step <= 0.0:
		return ""
	var candidates: Array[String] = []
	if not id.is_empty():
		candidates.append(id)
	var level: int = source.cell(centre).z
	var middle: Vector2 = focus()
	var at: Vector2 = middle + Vector2(at_position.x - size.x * 0.5, size.y * 0.5 - at_position.y) / step
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			var other: String = drawn(Vector3i(roundi(at.x) + x, roundi(at.y) + y, level))
			if not other.is_empty() and not other in candidates:
				candidates.append(other)
	var best: String = ""
	var nearest: float = step * 0.5
	for room: String in candidates:
		var cell: Vector3i = source.cell(room)
		var half: Vector2 = size * 0.5 + Vector2(cell.x - middle.x, middle.y - cell.y) * step
		for link: Dictionary in look(room)["links"]:
			if not link["level"]:
				continue
			var start: Array = link_end(link["side"], half, step)
			var tip: Vector2 = (start[0] as Vector2) + (start[1] as Vector2) * step * 0.45
			var distance: float = tip.distance_to(at_position)
			if distance <= nearest:
				nearest = distance
				best = source.name_of(link["to"]) if shows(link["to"]) else "an unknown room"
				var way: int = source.cell(link["to"]).z - cell.z
				best = "%s (%s)" % [best, "a level up" if way > 0 else "a level down"]
	if not best.is_empty():
		return best
	if not id.is_empty() and source != null:
		var room_name: String = source.name_of(id) if shows(id) else "Undiscovered"
		var tag: String = seed_room(id)
		if tag.is_empty():
			tag = id
		return "%s · #%s" % [room_name, tag]
	return ""


func _clear_hover() -> void:
	if not _hovered_room.is_empty():
		_hovered_room = ""
		_marks.queue_redraw()
	if not _dragging:
		mouse_default_cursor_shape = Control.CURSOR_ARROW

func hovered_room() -> String:
	return _hovered_room

func is_dragging() -> bool:
	return _dragging

func tip_at(point: Vector2) -> String:
	return _get_tooltip(point)

func seed_room(id: String) -> String:
	return source.seed_room(id) if source != null and not id.is_empty() else ""

func feed_event(event: InputEvent) -> void:
	_gui_input(event)

func _gui_input(event: InputEvent) -> void:
	event = pointer.mapped(event)
	if event is InputEventPanGesture:
		if touchpad_gestures:
			pan_by(-(event as InputEventPanGesture).delta * 20.0)
			accept_event()
		return
	if event is InputEventMagnifyGesture:
		var magnify := event as InputEventMagnifyGesture
		if touchpad_gestures and magnify.factor > 0.0:
			zoom_by(magnify.factor)
			accept_event()
		return
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP or button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if button.pressed:
				zoom_by(1.0 / ZOOM_STEP if button.button_index == MOUSE_BUTTON_WHEEL_UP else ZOOM_STEP)
			accept_event()
			return
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed and large:
				var axis: Array = needle_axis()
				if button.position.distance_to(axis[0] as Vector2) <= float(axis[2]) + 6.0:
					compass_clicked.emit()
					accept_event()
					return
			if button.pressed and take_presses.is_valid() and bool(take_presses.call()):
				room_pressed.emit(seed_room(room_at(button.position)))
				accept_event()
				return
			if button.pressed and button.double_click:
				_dragging = false
				mouse_default_cursor_shape = Control.CURSOR_ARROW
				var hit_id: String = room_at(button.position)
				if not hit_id.is_empty() and hit_id != centre and hit_id != body and shows(hit_id):
					var travel_target: String = seed_room(hit_id)
					room_travel_requested.emit(travel_target if not travel_target.is_empty() else hit_id)
				else:
					recentre()
				accept_event()
				return
			_dragging = button.pressed
			_drag_at = button.position
			mouse_default_cursor_shape = Control.CURSOR_DRAG if _dragging else (Control.CURSOR_POINTING_HAND if not _hovered_room.is_empty() else Control.CURSOR_ARROW)
			accept_event()
		elif button.button_index == MOUSE_BUTTON_MIDDLE:
			if button.pressed:
				_middle_down = true
				_middle_moved = false
				_middle_at = button.position
				_drag_at = button.position
				mouse_default_cursor_shape = Control.CURSOR_DRAG
			elif _middle_down:
				_middle_down = false
				if not _middle_moved:
					recentre()
				mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not _hovered_room.is_empty() else Control.CURSOR_ARROW
			accept_event()
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			if button.pressed:
				_right_down = true
				_right_at = button.position
			elif _right_down:
				_right_down = false
				var id: String = room_at(button.position)
				if button.position.distance_to(_right_at) <= 6.0:
					room_menu_requested.emit(seed_room(id), get_global_transform_with_canvas() * button.position)
			accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging:
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
			_dragging = false
			mouse_default_cursor_shape = Control.CURSOR_ARROW
		else:
			pan_by(motion.position - _drag_at)
			_drag_at = motion.position
		accept_event()
	elif motion != null and _middle_down:
		if motion.button_mask & MOUSE_BUTTON_MASK_MIDDLE == 0:
			_middle_down = false
			mouse_default_cursor_shape = Control.CURSOR_ARROW
		else:
			if motion.position.distance_to(_middle_at) > 4.0:
				_middle_moved = true
			pan_by(motion.position - _drag_at)
			_drag_at = motion.position
		accept_event()
	elif motion != null:
		var over: String = room_at(motion.position)
		if over != _hovered_room:
			_hovered_room = over
			_marks.queue_redraw()
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not over.is_empty() else Control.CURSOR_ARROW
