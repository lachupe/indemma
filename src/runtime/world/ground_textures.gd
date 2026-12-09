class_name GroundTextures
extends RefCounted

# The textures the land draws the rooms of level 0 by, and their uploads: the mask with its chain of mipmaps, the
# grounds, roads and offsets, the rooms seen from the character's eyes (sight) and the rooms built in detail (detail),
# each an Image kept and a texture handed to the land's materials. Moved out of WorldTerrain as they were
# (docs/current/architecture.md, "Split files"), which makes one of these (WorldTerrain.textures) and keeps forwarders for what
# the tests read. World layer: it reads the land's node (its materials, its surface, the level drawn, the distant map)
# and the take-up's base (GroundTakeup), and names LocalSpaceRoot and MapHorizon.
#
# The textures the land draws level 0 by, kept (docs/current/world-streaming.md, "Level 0 residency"). Every update of the mask made
# a new Image of its 3.3 MB, worked its mipmaps out on the main thread and handed the whole to the land, and made and
# handed over three more of the grounds, roads and offsets, changed or not. Now each is an Image made once and kept, and
# only what changed goes into it:
#   - the mask's image holds its whole chain of mipmaps (_mask_chain, as Image.generate_mipmaps() lays them out). Its
#     level 0 is the base's bytes (base.mask); the texels changed are kept in tiles (base.tiles, GroundRaster.MIP_TILE
#     square), and a job on a worker (the JobQueue `jobs`, owner GROUND_JOBS; GroundRaster.mipmap_work()) works the chain
#     out again over them from a copy of the
#     base and the chain as it was, or whole where the base was worked out afresh (_mask_whole) or too much changed. Its
#     result is taken up on the main thread (poll(), take_mipmaps()) and handed to the land; one job at a time, and what
#     changes meanwhile waits for the next. The job is stamped: a base worked out afresh bumps it, and a job made for the
#     base before is dropped.
#   - grounds, roads and offsets: an image each, the cells changed since it was handed over kept as a Rect2i (base.dirty,
#     GROUNDS, ROADS, OFFSETS) and written into it texel by texel, or the bytes handed over whole where the base was
#     worked out afresh or the rectangle is large; a texture untouched is not handed over again.
# Godot has no partial update of a texture (RenderingServer.texture_2d_update() takes the whole image), so what changed
# is handed over whole, but only it, and no Image is made for it.
#
# Main thread only.

const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
const MASK_TEXELS: int = GroundRaster.MASK_TEXELS

## The land this works for, whose members it reads and whose counters it adds to; and the land's take-up, whose base
## and chain it hands over.
var terrain: WorldTerrainScript
var takeup: GroundTakeup

func _init(land: WorldTerrainScript) -> void:
	terrain = land
	takeup = land.takeup

## The mask's texture, its whole chain of mipmaps in it (adopt_chain()).
var mask_texture: ImageTexture
## A rectangle of more cells than this is handed over whole: set_pixel() by the texel costs more past it.
const SYNC_CELLS_MOST: int = 256
const GROUNDS: int = GroundRaster.GROUNDS
const ROADS: int = GroundRaster.ROADS
const OFFSETS: int = GroundRaster.OFFSETS
var _mask_image: Image
## The mask of a storey with no ground floor under it, nothing marked, made once for the surface's size; and which of the
## two the land has.
var _empty_texture: ImageTexture
var _mask_bound: ImageTexture
## The grounds', roads' and offsets' images (whether they are to go whole is the take-up's, _whole; the cells changed
## are the base's to note: base.dirty).
var _images: Array[Image] = [null, null, null]
var _sight_image: Image
var _detail_image: Image

## Cells each way of the box round the character that the detail mask covers: the window (17 cells) with room for
## rooms drawn over several cells and the footprints of the spaces standing round it. A room built in detail
## outside it is drawn over by the land, 0.3 under its floor.
const DETAIL_CELLS: int = 96
var grounds_texture: ImageTexture
var roads_texture: ImageTexture
var offsets_texture: ImageTexture
var detail_texture: ImageTexture
## The detail mask's texels as last handed to the land, DETAIL_CELLS * MASK_TEXELS square (update_detail()).
var detail_bytes := PackedByteArray()
var _detail_corner := Vector2i.ZERO
var _detail_key: String = ""

## The rooms seen from the character's eyes that were not entered (DiscoveryPolicy.seen, look();
## docs/current/world-streaming.md, "Level 0 residency"): near the body, built in detail, and changing with every look out of the eyes. They
## were laid into a copy of the whole mask (3.3 MB), which was handed to the land again with its mipmaps at each look;
## now the mask stays as it is and they come in a small texture of their own over a box of the mask's texels round them
## (update_sight()): in r the mark the mask takes with them where they change it (by the mask's rule over the base as it
## stands, seen_marks()), 0 elsewhere; in g by how much, whose mipmaps the land adds to the mask's for its calm
## (world_terrain.gdshader's mark_at(), sight_near()). sight_marks keeps those marks by texel of the mask, sight_bytes
## the texture's texels (RG8, sight_box.z by sight_box.w), and sight_box where it lies in the mask's texels.
var sight_texture: ImageTexture
var sight_bytes := PackedByteArray()
var sight_box := Vector4i.ZERO
var sight_marks: Dictionary[int, int] = {}
var sight_on: bool = false
var _sight_key: String = ""
## The sight box's side at the least, in texels, and what its edges fall on: the calm reads the mask's mipmaps two and a
## half levels down from a texel a cell (the shader's near_rooms()), levels 3 and 4, whose texels are blocks of 8 and 16
## of the mask's from its corner (Image.generate_mipmaps() halves, rounding down); the box's edges lie on those blocks,
## so its own levels' texels are blocks of the mask's, and a block of nothing all round keeps its edges, which a read
## outside it repeats, at nothing.
const SIGHT_TEXELS: int = 128
const SIGHT_BLOCK: int = 16


## The mask the land reads: the base's (its chain as last taken up) where the land draws the ground floor's rooms and one
## has come, else the empty one.
func bind_mask() -> void:
	var texture: ImageTexture = mask_texture if terrain.rooms_drawn and takeup._mask_ready and mask_texture != null else empty_texture()
	if texture == _mask_bound:
		return
	_mask_bound = texture
	for each: ShaderMaterial in terrain.materials:
		each.set_shader_parameter("room_mask", texture)

## The mask with nothing marked, its mipmaps too, made once for the surface's size.
func empty_texture() -> ImageTexture:
	var width: int = terrain.surface.width * MASK_TEXELS
	var height: int = terrain.surface.height * MASK_TEXELS
	if _empty_texture == null or _empty_texture.get_width() != width or _empty_texture.get_height() != height:
		terrain.count("images_made")
		terrain.count("textures_made")
		_empty_texture = ImageTexture.create_from_image(Image.create_empty(width, height, true, Image.FORMAT_R8))
	return _empty_texture

## The mask's chain of mipmaps `chain` into the mask's image, kept, and its texture (take_mipmaps(), take_base()).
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

## Hands the land the rooms' grounds, roads and offsets that changed (base.dirty, _whole), each into its image kept
## (hand_over()); a texture nothing changed in is not handed over.
func upload_grounds() -> void:
	for each: ShaderMaterial in terrain.materials:
		each.set_shader_parameter("rooms_drawn", terrain.rooms_drawn)
	var size: int = terrain.surface.width * terrain.surface.height * 4
	if takeup.base.grounds.size() != size:
		return
	var dirty: Array[Rect2i] = takeup.base.dirty
	for which: int in [GROUNDS, ROADS, OFFSETS]:
		if takeup._whole[which] or dirty[which].has_area():
			hand_over(which)

## One of the grounds (GROUNDS), roads and offsets into its image and to the land: the rectangle changed texel by texel
## (set_pixel(), exact for every byte: v / 255.0 comes back as v), or the bytes whole where the base was worked out afresh or
## the rectangle is large (set_data()). The image and the texture are made the first time only.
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
		# The two share the bytes until one is written, which copies them (0.3 ms): the array now, in this frame that
		# worked the base out, rather than in the next discovery's.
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
	var texture: ImageTexture = grounds_texture if which == GROUNDS else roads_texture if which == ROADS else offsets_texture
	if texture != null and texture.get_width() == width and texture.get_height() == height:
		texture.update(image)
	else:
		terrain.count("textures_made")
		texture = ImageTexture.create_from_image(image)
		var parameter: String = "room_grounds" if which == GROUNDS else "room_roads" if which == ROADS else "room_offsets"
		for each: ShaderMaterial in terrain.materials:
			each.set_shader_parameter(parameter, texture)
		match which:
			GROUNDS:
				grounds_texture = texture
			ROADS:
				roads_texture = texture
			_:
				offsets_texture = texture
	terrain.count("grounds_uploads")

## The rooms seen from the character's eyes handed to the land (sight_texture), again only when they changed
## (DiscoveryPolicy.sight_revision) or the mask did: the rooms of the world on the level drawn, marked as the mask would
## take them (seen_marks()), in a box of the mask's texels round them with its mipmaps (SIGHT_TEXELS square at the
## least, its edges on SIGHT_BLOCK, a block of nothing round the marks). With none seen the land is told so (sight_on),
## and nothing is made.
func update_sight(catalogue: MapCatalogue) -> void:
	var policy: DiscoveryPolicy = catalogue.discovery
	var key: String = "%d|%s" % [policy.sight_revision, terrain._mask_key]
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
		# The blocks the marks lie in and a block more each way, in a square of SIGHT_TEXELS or more round them.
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
			sight_bytes[index + 1] = mark - (takeup.base.mask[at] if terrain.rooms_drawn else 0)
		# Into the image kept for it (its mipmaps made in the image's own copy: sight_bytes stays level 0).
		if _sight_image == null:
			terrain.count("images_made")
			_sight_image = Image.new()
		_sight_image.set_data(side, side, false, Image.FORMAT_RG8, sight_bytes)
		_sight_image.generate_mipmaps()
		if sight_texture == null or sight_texture.get_width() != side:
			terrain.count("textures_made")
			sight_texture = ImageTexture.create_from_image(_sight_image)
			for each: ShaderMaterial in terrain.materials:
				each.set_shader_parameter("sight_mask", sight_texture)
		else:
			sight_texture.update(_sight_image)
	for each: ShaderMaterial in terrain.materials:
		each.set_shader_parameter("sight_on", sight_on)
		each.set_shader_parameter("sight_box", sight_box)
	terrain.count("sight_us", Time.get_ticks_usec() - started)
	terrain.count("sight_updates")

## What the rooms seen (`rects`, in cells of the world) change of the mask the land sees, by texel of the mask: the mark
## each such texel takes with them, as a room is marked (GroundRaster.seen_marks()) -- over the base as it stands, or
## over nothing where the land draws no rooms -- but into a few texels of their own: the base is neither copied nor
## touched. The mask with these laid over it is the bytes update_mask() handed the land before, the rooms seen marked
## into a copy of it (tests/ground_model_smoke.gd).
func seen_marks(rects: Array[Rect2]) -> Dictionary[int, int]:
	var drawn: bool = terrain.rooms_drawn and takeup.base.mask.size() == terrain.surface.width * terrain.surface.height * MASK_TEXELS * MASK_TEXELS
	return GroundRaster.seen_marks(takeup.base if drawn else null, terrain.surface.west, terrain.surface.north, terrain.surface.width, terrain.surface.height, rects)

## The detail mask (FIX.22): which texels of the box round the character (DETAIL_CELLS) the rooms built in detail cover,
## by the rule of the mask (GroundRaster.mark_in()), and the footprints of the spaces built there. The land gives way to a room of
## the mask there only; elsewhere it draws the room as ground (room_grounds). What is built in detail is what the
## distant map hides the tiles of (MapHorizon.hidden_ids, hidden_tiles), which the window hands it as rooms stream in
## and leave, so this follows the window without a pass over the level.
static func detail_changed(before: PackedByteArray, before_corner: Vector2i, after: PackedByteArray, after_corner: Vector2i,
		side: int) -> Rect2i:
	var held_before: bool = before.size() == side * side
	var held_after: bool = after.size() == side * side
	var low := Vector2i(1 << 30, 1 << 30)
	var high := Vector2i(-(1 << 30), -(1 << 30))
	var first_row: int = mini(before_corner.y if held_before else after_corner.y, after_corner.y if held_after else before_corner.y)
	var last_row: int = maxi(before_corner.y if held_before else after_corner.y, after_corner.y if held_after else before_corner.y) + side
	var first: int = mini(before_corner.x if held_before else after_corner.x, after_corner.x if held_after else before_corner.x)
	var last: int = maxi(before_corner.x if held_before else after_corner.x, after_corner.x if held_after else before_corner.x) + side
	var shared_first: int = maxi(before_corner.x, after_corner.x)
	var shared_last: int = mini(before_corner.x, after_corner.x) + side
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

func update_detail() -> void:
	if terrain._horizon == null or terrain.surface == null or not terrain.surface.loaded or terrain.materials.is_empty():
		return
	var catalogue: MapCatalogue = terrain._horizon._kept_catalogue
	if catalogue == null:
		return
	var layout: MapLayout = catalogue.layout
	var centre := Vector2i(roundi(terrain.focus_xz.x / Grid.SIZE) + terrain.origin.x, roundi(-terrain.focus_xz.y / Grid.SIZE) + terrain.origin.y)
	var key: String = "%d|%d|%d|%s|%d|%s" % [terrain._horizon.detail_revision, centre.x, centre.y, terrain.rooms_drawn, terrain._horizon.level,
		terrain._horizon.frame]
	if key == _detail_key:
		return
	_detail_key = key
	var west: int = centre.x - DETAIL_CELLS / 2
	var north: int = centre.y + DETAIL_CELLS / 2 - 1
	var side: int = DETAIL_CELLS * MASK_TEXELS
	var bytes := PackedByteArray()
	bytes.resize(side * side)
	var partial: Dictionary = {}
	var box := Rect2(west - 0.5, north - DETAIL_CELLS + 0.5, DETAIL_CELLS, DETAIL_CELLS)
	# The rooms of level 0 built in detail: on the ground only, for on a storey the window builds the storey's. The batch
	# drawn is then the world's level 0, which holds no other rooms. A room of one whole cell marks its texels here, the
	# rest by the mask's rule (GroundRaster.mark_in()): it is done again at every room the window streams in or lets go.
	if terrain._horizon.level == 0 and terrain._horizon.frame == MapLayout.WORLD:
		var surfaced: bool = layout.ground != null and layout.ground.owns_any()
		for id: String in terrain._horizon.hidden_ids:
			# A room the surface owns gives the land no hole: the land draws its ground (GroundHeight.land_holds(), R2).
			# A deck over owned ground gives none either: the land runs on under the bridge (land_under_deck(), root B).
			if surfaced and layout.ground.land_draws(id):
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
		for space: StringName in terrain._horizon.hidden_tiles:
			# A footprint the land owns cuts no hole (GroundDiscovery.foot_rule(), GroundEdges.land_owns_foot()): the land draws its
			# cells, the rooms of the world standing in them too. Marked here, the land gave way where nothing else draws a floor: a
			# portal set between two rooms (space:ruins-under-the-bluff over 12216) showed the sky as a flat dark square (MAPEDIT.1117).
			var cells: Array = takeup.base.space_cells.get(space, [])
			if surfaced and GroundEdges.land_owns_foot(layout, space, cells):
				continue
			for cell: Vector3i in cells:
				GroundRaster.mark_in(bytes, RectIndex.cell_rect(cell), partial, west, north, DETAIL_CELLS, DETAIL_CELLS)
	var corner := Vector2i(west * MASK_TEXELS, -north * MASK_TEXELS)
	var moved: Rect2i = detail_changed(detail_bytes, _detail_corner, bytes, corner, side)
	_detail_corner = corner
	detail_bytes = bytes
	if moved.has_area():
		var region: Array[Rect2] = [detail_cells(moved)]
		terrain.land_changed_in(region, "the detail mask")
	if _detail_image == null:
		terrain.count("images_made")
		_detail_image = Image.new()
	_detail_image.set_data(side, side, false, Image.FORMAT_R8, bytes)
	if detail_texture == null:
		terrain.count("textures_made")
		detail_texture = ImageTexture.create_from_image(_detail_image)
		for each: ShaderMaterial in terrain.materials:
			each.set_shader_parameter("detail_mask", detail_texture)
	else:
		detail_texture.update(_detail_image)
	var offset := Vector2i((west - terrain.surface.west) * MASK_TEXELS, (terrain.surface.north - north) * MASK_TEXELS)
	for each: ShaderMaterial in terrain.materials:
		each.set_shader_parameter("detail_box", Vector4i(offset.x, offset.y, side, side))
