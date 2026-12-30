class_name GroundTextures
extends RefCounted


const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const MASK_TEXELS: int = GroundRaster.MASK_TEXELS

var terrain: WorldTerrainScript
var takeup: GroundTakeup

func _init(land: WorldTerrainScript) -> void:
	terrain = land
	takeup = land.takeup

var mask_texture: ImageTexture
const SYNC_CELLS_MOST: int = 256
const GROUNDS: int = GroundRaster.GROUNDS
const ROADS: int = GroundRaster.ROADS
const OFFSETS: int = GroundRaster.OFFSETS
const OWNED_LAYER: int = 3
var _mask_image: Image
var _empty_texture: ImageTexture
var _mask_bound: ImageTexture
var _images: Array[Image] = [null, null, null]
var _detail_image: Image

const DETAIL_CELLS: int = 96
var room_fields: Texture2DArray
var detail_bytes := PackedByteArray()
var _detail_key: String = ""

class Patch:
	var key: String
	var ids: Array = []
	var spaces: Array = []
	var room: int = 0
	var space: int = 0
	var cell: int = 0
	var bytes := PackedByteArray()
	var partial: Dictionary = {}
	var left_of: int = -1
	var left: Dictionary[Vector2i, bool] = {}

var _patch: Patch

func reset_detail() -> void:
	_detail_key = ""
	_patch = null

var sight_bytes := PackedByteArray()
var sight_box := Vector4i.ZERO
var sight_marks: Dictionary[int, int] = {}
var sight_on: bool = false
var _sight_key: String = ""
const SIGHT_TEXELS: int = 128
const SIGHT_BLOCK: int = 16


func bind_mask() -> void:
	var texture: ImageTexture = mask_texture if terrain.rooms_drawn and takeup._mask_ready and mask_texture != null else empty_texture()
	if texture == _mask_bound:
		return
	_mask_bound = texture
	LandBind.room_mask(terrain.materials, texture)

func empty_texture() -> ImageTexture:
	var width: int = terrain.surface.width * MASK_TEXELS
	var height: int = terrain.surface.height * MASK_TEXELS
	if _empty_texture == null or _empty_texture.get_width() != width or _empty_texture.get_height() != height:
		terrain.count("images_made")
		terrain.count("textures_made")
		_empty_texture = ImageTexture.create_from_image(Image.create_empty(width, height, true, Image.FORMAT_R8))
	return _empty_texture

func adopt_chain(chain: PackedByteArray, width: int, height: int) -> void:
	takeup._mask_chain = chain
	if _mask_image == null:
		terrain.count("images_made")
		_mask_image = Image.new()
	_mask_image.set_data(width, height, true, Image.FORMAT_R8, takeup._mask_chain)
	if mask_texture == null or mask_texture.get_width() != width or mask_texture.get_height() != height:
		terrain.count("textures_made")
		mask_texture = ImageTexture.create_from_image(_mask_image)
		_mask_bound = null
	else:
		mask_texture.update(_mask_image)
	takeup._mask_ready = true
	terrain.count("mask_uploads")

func upload_grounds() -> void:
	var size: int = terrain.surface.width * terrain.surface.height * 4
	var ready: bool = takeup.base.grounds.size() == size
	LandBind.rooms_drawn(terrain.materials, terrain.rooms_drawn and ready)
	if not ready:
		return
	var dirty: Array[Rect2i] = takeup.base.dirty
	if room_fields != null and (room_fields.get_width() != terrain.surface.width or room_fields.get_height() != terrain.surface.height):
		room_fields = null
	for which: int in [GROUNDS, ROADS, OFFSETS]:
		if takeup._whole[which] or dirty[which].has_area() or room_fields == null:
			hand_over(which)
	if room_fields == null:
		terrain.count("textures_made")
		room_fields = LandBind.land_fields(_images[GROUNDS], LandBind.cells_of(terrain.surface), LandBind.owned_layer(terrain.owned_image, terrain.surface.width, terrain.surface.height))
		LandBind.room_fields(terrain.materials, room_fields)

func update_owned() -> void:
	if room_fields != null:
		room_fields.update_layer(LandBind.owned_layer(terrain.owned_image, terrain.surface.width, terrain.surface.height), OWNED_LAYER)

func room_image(which: int) -> Image:
	return _images[which] if room_fields != null else null

func hand_over(which: int) -> void:
	var bytes: PackedByteArray = takeup.base.grounds if which == GROUNDS else takeup.base.roads if which == ROADS else takeup.base.offsets
	var width: int = terrain.surface.width
	var height: int = terrain.surface.height
	var image: Image = _images[which]
	if image == null:
		terrain.count("images_made")
		image = Image.new()
		_images[which] = image
	var rect: Rect2i = takeup.base.dirty[which]
	if takeup._whole[which] or image.get_width() != width or image.get_height() != height or rect.get_area() > SYNC_CELLS_MOST:
		image.set_data(width, height, false, Image.FORMAT_RGBA8, bytes)
		bytes[0] = bytes[0]
		terrain.count("grounds_whole")
	else:
		for y: int in range(rect.position.y, rect.end.y):
			for x: int in range(rect.position.x, rect.end.x):
				var at: int = (y * width + x) * 4
				image.set_pixel(x, y, Color(bytes[at] / 255.0, bytes[at + 1] / 255.0, bytes[at + 2] / 255.0, bytes[at + 3] / 255.0))
		terrain.count("grounds_texels", rect.get_area())
	if which == GROUNDS and terrain.place != null:
		terrain.place.set_grounds(image, terrain.surface.west, terrain.surface.north)
		terrain.place.lit_changed(Rect2i(0, 0, width, height) if takeup._whole[which] else rect)
	takeup._whole[which] = false
	takeup.base.dirty[which] = Rect2i()
	if room_fields != null and which == GROUNDS:
		room_fields.update_layer(image, 0)
	terrain.count("grounds_uploads")

func update_sight(catalogue: MapCatalogue) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var has_mask: bool = terrain.rooms_drawn and takeup.base.mask.size() == terrain.surface.width * terrain.surface.height * MASK_TEXELS * MASK_TEXELS
	var key: String = "%d|%s|%s" % [policy.sight_revision, terrain._mask_key, has_mask]
	if key == _sight_key:
		return
	_sight_key = key
	var started: int = Time.get_ticks_usec()
	var layout: MapLayout = catalogue.layout
	var rects: Array[Rect2] = []
	for id: String in policy.seen:
		if layout.frame_of(id) == MapLayout.WORLD and layout.storey_of(id) == terrain.level:
			rects.append(layout.rect_of(id))
	sight_marks = seen_marks(rects)
	sight_on = not sight_marks.is_empty()
	if sight_on:
		var stride: int = terrain.surface.width * MASK_TEXELS
		var low := Vector2i(stride, terrain.surface.height * MASK_TEXELS)
		var high := Vector2i(-1, -1)
		for at: int in sight_marks:
			var texel := Vector2i(at % stride, at / stride)
			low = low.min(texel)
			high = high.max(texel)
		var first: Vector2i = (low / SIGHT_BLOCK - Vector2i.ONE) * SIGHT_BLOCK
		var end: Vector2i = (high / SIGHT_BLOCK + Vector2i(2, 2)) * SIGHT_BLOCK
		var side: int = maxi(SIGHT_TEXELS, maxi(end.x - first.x, end.y - first.y))
		var corner: Vector2i = first - (Vector2i(side, side) - (end - first)) / (2 * SIGHT_BLOCK) * SIGHT_BLOCK
		sight_box = Vector4i(corner.x, corner.y, side, side)
		sight_bytes = PackedByteArray()
		sight_bytes.resize(side * side)
		for at: int in sight_marks:
			var texel: Vector2i = Vector2i(at % stride, at / stride) - corner
			sight_bytes[texel.y * side + texel.x] = sight_marks[at]
		terrain.land_window.set_sight(sight_bytes, side)
	else:
		terrain.land_window.set_sight(PackedByteArray(), 0)
	LandBind.sight(terrain.materials, sight_on, sight_box)
	terrain.count("sight_us", Time.get_ticks_usec() - started)
	terrain.count("sight_updates")

func seen_marks(rects: Array[Rect2]) -> Dictionary[int, int]:
	var drawn: bool = terrain.rooms_drawn and takeup.base.mask.size() == terrain.surface.width * terrain.surface.height * MASK_TEXELS * MASK_TEXELS
	return GroundRaster.seen_marks(takeup.base if drawn else null, terrain.surface.west, terrain.surface.north, terrain.surface.width, terrain.surface.height, rects)

static func left_to_land(land_draws: bool, held: Dictionary[String, bool], id: String, floor_drawn: Callable) -> bool:
	return land_draws or (held.has(id) and not bool(floor_drawn.call(id)))

static func foot_cells_left_to_land(layout: MapLayout, space: StringName, held: Dictionary[String, bool],
		floor_drawn: Callable, box: Rect2, has_shell: bool = false) -> Dictionary[Vector2i, bool]:
	var left: Dictionary[Vector2i, bool] = {}
	if has_shell or layout.ground == null or not layout.miniature_space(space):
		return left
	for member: Variant in layout.space(space).get("members", []):
		var id: String = str(member)
		if not layout.room_table.has(id) or not layout.realised(id) or layout.storey_of(id) != 0:
			continue
		var rect: Rect2 = layout.rect_of(id)
		if not box.intersects(rect):
			continue
		var stays: bool = left_to_land(layout.ground.land_draws(id), held, id, floor_drawn)
		for cell: Vector3i in RectIndex.rect_cells(rect, 0):
			var at := Vector2i(cell.x, cell.y)
			left[at] = stays and bool(left.get(at, true))
	return left

func update_detail(budget: FrameBudget = null) -> void:
	if terrain._horizon == null or terrain.surface == null or not terrain.surface.loaded or terrain.materials.is_empty():
		return
	var catalogue: MapCatalogue = terrain._horizon._kept_catalogue
	if catalogue == null:
		return
	prepare_detail(terrain._horizon, catalogue.layout, budget)

func prepare_detail(horizon: MapHorizon, layout: MapLayout, budget: FrameBudget = null, until: int = -1) -> void:
	var centre := Vector2i(roundi(terrain.focus_xz.x / Grid.SIZE) + terrain.origin.x, roundi(-terrain.focus_xz.y / Grid.SIZE) + terrain.origin.y)
	var key: String = "%d|%d|%d|%s|%d|%s|%s" % [horizon.detail_revision, centre.x, centre.y, terrain.rooms_drawn, horizon.level,
		horizon.frame, terrain.held_floors_drawn()]
	if key == _detail_key:
		_patch = null
		return
	var started: int = Time.get_ticks_usec()
	var left: int = mini(2000, budget.take(&"land.detail", MapWindow.PRIORITY_FILL)) if budget != null else -1
	if left == 0:
		return
	if left > 0:
		until = started + left if until < 0 else mini(until, started + left)
	if _patch == null or _patch.key != key:
		_patch = Patch.new()
		_patch.key = key
		_patch.bytes.resize(DETAIL_CELLS * DETAIL_CELLS * MASK_TEXELS * MASK_TEXELS)
		if horizon.level == 0 and horizon.frame == MapLayout.WORLD:
			_patch.ids = horizon.hidden_ids.keys()
			_patch.spaces = horizon.hidden_tiles.keys()
	advance_detail(layout, centre, until)
	var elapsed: int = Time.get_ticks_usec() - started
	terrain.count("detail_us", elapsed)
	if budget != null:
		budget.spent(&"land.detail", elapsed)

func advance_detail(layout: MapLayout, centre: Vector2i, until: int) -> void:
	var west: int = centre.x - DETAIL_CELLS / 2
	var north: int = centre.y + DETAIL_CELLS / 2 - 1
	var side: int = DETAIL_CELLS * MASK_TEXELS
	var bytes: PackedByteArray = _patch.bytes
	var partial: Dictionary = _patch.partial
	var box := Rect2(west - 0.5, north - DETAIL_CELLS + 0.5, DETAIL_CELLS, DETAIL_CELLS)
	if not _patch.ids.is_empty() or not _patch.spaces.is_empty():
		var surfaced: bool = layout.ground != null and layout.ground.owns_any()
		var held: Dictionary[String, bool] = terrain.held_rooms()
		while _patch.room < _patch.ids.size():
			if until >= 0 and Time.get_ticks_usec() >= until:
				return
			var id: String = _patch.ids[_patch.room]
			_patch.room += 1
			if surfaced and left_to_land(layout.ground.land_draws(id), held, id, terrain.floor_drawn):
				continue
			var rect: Rect2 = layout.rect_of(id)
			var x: float = rect.position.x + 0.5
			var y: float = rect.position.y + 0.5
			if rect.size == Vector2.ONE and x == floorf(x) and y == floorf(y):
				var i: int = (int(x) - west) * MASK_TEXELS
				var j: int = (north - int(y)) * MASK_TEXELS
				if i < 0 or j < 0 or i >= side or j >= side:
					continue
				for b: int in range(MASK_TEXELS):
					for a: int in range(MASK_TEXELS):
						bytes[(j + b) * side + i + a] = 255
				continue
			if box.intersects(rect):
				GroundRaster.mark_in(bytes, rect, partial, west, north, DETAIL_CELLS, DETAIL_CELLS)
		while _patch.space < _patch.spaces.size():
			if until >= 0 and Time.get_ticks_usec() >= until:
				return
			var space: StringName = _patch.spaces[_patch.space]
			var cells: Array = takeup.base.space_cells.get(space, [])
			if _patch.cell > 0 or not surfaced or not FootRead.land_owns_foot(layout, space, cells):
				if _patch.left_of != _patch.space:
					_patch.left_of = _patch.space
					_patch.left.clear()
					if surfaced:
						_patch.left = foot_cells_left_to_land(layout, space, held, terrain.floor_drawn, box, terrain.space_has_shell(space))
				while _patch.cell < cells.size():
					if until >= 0 and Time.get_ticks_usec() >= until:
						return
					var cell: Vector3i = cells[_patch.cell]
					var rect: Rect2 = RectIndex.cell_rect(cell)
					if box.intersects(rect) and not _patch.left.get(Vector2i(cell.x, cell.y), false):
						GroundRaster.mark_in(bytes, rect, partial, west, north, DETAIL_CELLS, DETAIL_CELLS)
					_patch.cell += 1
			_patch.cell = 0
			_patch.space += 1
	_detail_key = _patch.key
	_patch = null
	detail_bytes = bytes
	if _detail_image == null:
		terrain.count("images_made")
		_detail_image = Image.new()
	_detail_image.set_data(side, side, false, Image.FORMAT_R8, bytes)
	terrain.land_window.set_detail(_detail_image)
	var offset := Vector2i((west - terrain.surface.west) * MASK_TEXELS, (terrain.surface.north - north) * MASK_TEXELS)
	LandBind.detail_box(terrain.materials, Vector4i(offset.x, offset.y, side, side))
