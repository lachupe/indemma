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
var _mask_image: Image
var _empty_texture: ImageTexture
var _mask_bound: ImageTexture
var _images: Array[Image] = [null, null, null]
var _sight_image: Image
var _detail_image: Image

const DETAIL_CELLS: int = 96
var room_fields: Texture2DArray
var detail_bytes := PackedByteArray()
var _detail_corner := Vector2i.ZERO
var _detail_key: String = ""

class Patch:
	var key: String
	var ids: Array = []
	var spaces: Array = []
	var room: int = 0
	var space: int = 0
	var cell: int = 0
	var row: int = 0
	var bytes := PackedByteArray()
	var partial: Dictionary = {}
	var changed := Rect2i()

var _patch: Patch

func reset_detail() -> void:
	_detail_key = ""
	_patch = null

var sight_texture: ImageTexture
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
		room_fields = LandBind.fields_of(_images[GROUNDS], _images[ROADS], _images[OFFSETS], LandBind.cells_of(terrain.surface))
		LandBind.room_fields(terrain.materials, room_fields)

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
	takeup._whole[which] = false
	takeup.base.dirty[which] = Rect2i()
	if room_fields != null:
		room_fields.update_layer(image, which)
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
		sight_bytes.resize(side * side * 2)
		for at: int in sight_marks:
			var texel: Vector2i = Vector2i(at % stride, at / stride) - corner
			var index: int = (texel.y * side + texel.x) * 2
			var mark: int = sight_marks[at]
			sight_bytes[index] = mark
			sight_bytes[index + 1] = mark - (takeup.base.mask[at] if has_mask else 0)
		if _sight_image == null:
			terrain.count("images_made")
			_sight_image = Image.new()
		_sight_image.set_data(side, side, false, Image.FORMAT_RG8, sight_bytes)
		_sight_image.generate_mipmaps()
		if sight_texture == null or sight_texture.get_width() != side:
			terrain.count("textures_made")
			sight_texture = ImageTexture.create_from_image(_sight_image)
			LandBind.sight_mask(terrain.materials, sight_texture)
		else:
			sight_texture.update(_sight_image)
	LandBind.sight(terrain.materials, sight_on, sight_box)
	terrain.count("sight_us", Time.get_ticks_usec() - started)
	terrain.count("sight_updates")

func seen_marks(rects: Array[Rect2]) -> Dictionary[int, int]:
	var drawn: bool = terrain.rooms_drawn and takeup.base.mask.size() == terrain.surface.width * terrain.surface.height * MASK_TEXELS * MASK_TEXELS
	return GroundRaster.seen_marks(takeup.base if drawn else null, terrain.surface.west, terrain.surface.north, terrain.surface.width, terrain.surface.height, rects)

static func detail_changed(before: PackedByteArray, before_corner: Vector2i, after: PackedByteArray, after_corner: Vector2i,
		side: int, start_row: int = 0, rows: int = -1) -> Rect2i:
	var held_before: bool = before.size() == side * side
	var held_after: bool = after.size() == side * side
	if not held_before and not held_after:
		return Rect2i()
	if held_before and held_after and before_corner == after_corner:
		var start: int = start_row * side
		var stop: int = mini(start_row + rows, side) * side if rows >= 0 else before.size()
		if before.slice(start, stop) == after.slice(start, stop):
			return Rect2i()
	if held_before and held_after and (absi(before_corner.x - after_corner.x) >= side or absi(before_corner.y - after_corner.y) >= side):
		var lost: Rect2i = detail_changed(before, before_corner, PackedByteArray(), before_corner, side, start_row, rows)
		var gained: Rect2i = detail_changed(PackedByteArray(), after_corner, after, after_corner, side, start_row, rows)
		if not lost.has_area():
			return gained
		return lost.merge(gained) if gained.has_area() else lost
	var low := Vector2i(1 << 30, 1 << 30)
	var high := Vector2i(-(1 << 30), -(1 << 30))
	var first_row: int = mini(before_corner.y if held_before else after_corner.y, after_corner.y if held_after else before_corner.y)
	var last_row: int = maxi(before_corner.y if held_before else after_corner.y, after_corner.y if held_after else before_corner.y) + side
	var first: int = mini(before_corner.x if held_before else after_corner.x, after_corner.x if held_after else before_corner.x)
	var last: int = maxi(before_corner.x if held_before else after_corner.x, after_corner.x if held_after else before_corner.x) + side
	var shared_first: int = maxi(before_corner.x, after_corner.x)
	var shared_last: int = mini(before_corner.x, after_corner.x) + side
	first_row += start_row
	if rows >= 0:
		last_row = mini(first_row + rows, last_row)
	for row: int in range(first_row, last_row):
		var b: int = row - before_corner.y
		var a: int = row - after_corner.y
		var in_before: bool = held_before and b >= 0 and b < side
		var in_after: bool = held_after and a >= 0 and a < side
		if not in_before and not in_after:
			continue
		if in_before and in_after and shared_last > shared_first:
			var b_row: PackedByteArray = before.slice(b * side, (b + 1) * side)
			var a_row: PackedByteArray = after.slice(a * side, (a + 1) * side)
			var b_in: PackedByteArray = b_row.slice(shared_first - before_corner.x, shared_last - before_corner.x)
			var a_in: PackedByteArray = a_row.slice(shared_first - after_corner.x, shared_last - after_corner.x)
			if b_in == a_in and b_row.count(0) - b_in.count(0) == side - b_in.size() and a_row.count(0) - a_in.count(0) == side - a_in.size():
				continue
		elif (in_before and before.slice(b * side, (b + 1) * side).count(0) == side and not in_after) \
				or (in_after and after.slice(a * side, (a + 1) * side).count(0) == side and not in_before):
			continue
		for x: int in range(first, last):
			var bx: int = x - before_corner.x
			var ax: int = x - after_corner.x
			var was: bool = in_before and bx >= 0 and bx < side and before[b * side + bx] > 127
			var now: bool = in_after and ax >= 0 and ax < side and after[a * side + ax] > 127
			if was != now:
				low = low.min(Vector2i(x, row))
				high = high.max(Vector2i(x, row))
	if high.x < low.x:
		return Rect2i()
	return Rect2i(low, high - low + Vector2i.ONE)

static func detail_cells(texels: Rect2i) -> Rect2:
	var per: float = float(MASK_TEXELS)
	return Rect2(float(texels.position.x) / per - 0.5, -float(texels.end.y) / per + 0.5, float(texels.size.x) / per, float(texels.size.y) / per)

static func left_to_land(land_draws: bool, held: Dictionary[String, bool], id: String, floor_drawn: Callable) -> bool:
	return land_draws or (held.has(id) and not bool(floor_drawn.call(id)))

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
				while _patch.cell < cells.size():
					if until >= 0 and Time.get_ticks_usec() >= until:
						return
					var cell: Vector3i = cells[_patch.cell]
					GroundRaster.mark_in(bytes, RectIndex.cell_rect(cell), partial, west, north, DETAIL_CELLS, DETAIL_CELLS)
					_patch.cell += 1
			_patch.cell = 0
			_patch.space += 1
	var corner := Vector2i(west * MASK_TEXELS, -north * MASK_TEXELS)
	var height: int = side
	var shift: Vector2i = (corner - _detail_corner).abs()
	if not detail_bytes.is_empty() and shift.x < side and shift.y < side:
		height += shift.y
	while _patch.row < height:
		if until >= 0 and Time.get_ticks_usec() >= until:
			return
		var change: Rect2i = detail_changed(detail_bytes, _detail_corner, bytes, corner, side, _patch.row, 8)
		if change.has_area():
			_patch.changed = _patch.changed.merge(change) if _patch.changed.has_area() else change
		_patch.row += 8
	if until >= 0 and Time.get_ticks_usec() >= until:
		return
	var moved: Rect2i = _patch.changed
	_detail_key = _patch.key
	_patch = null
	_detail_corner = corner
	detail_bytes = bytes
	if moved.has_area():
		var region: Array[Rect2] = [detail_cells(moved)]
		terrain.land_changed_in(region, "the detail mask")
	if _detail_image == null:
		terrain.count("images_made")
		_detail_image = Image.new()
	_detail_image.set_data(side, side, false, Image.FORMAT_R8, bytes)
	terrain.land_window.set_detail(_detail_image)
	var offset := Vector2i((west - terrain.surface.west) * MASK_TEXELS, (terrain.surface.north - north) * MASK_TEXELS)
	LandBind.detail_box(terrain.materials, Vector4i(offset.x, offset.y, side, side))
