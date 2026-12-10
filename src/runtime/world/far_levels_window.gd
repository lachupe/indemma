class_name FarLevelsWindow
extends RefCounted

const RING: int = 5
const LEVELS_MOST: int = 3

var file: FarLevelsFile
var rings: Array[TileRing] = []
var texture: Texture2DArray
var decode: bool = false

static func open(folder: String) -> FarLevelsWindow:
	if not FarLevelsFile.exists(folder):
		push_error("FarLevelsWindow: no %s in %s: past the near levels the land draws as open sea (%s)" % [FarLevelsFile.PART_NAME % 0, folder, FarLevelsFile.WRITER])
		return null
	var read: FarLevelsFile = FarLevelsFile.open(folder)
	if read == null:
		return null
	var shapes: Array[FarLevelsFile.Level] = read.levels()
	var whole: Rect2i = whole_tiles(read.tiles_of(shapes.size() - 1))
	var whole_ring: int = maxi(1, maxi(whole.size.x, whole.size.y))
	var why: String = ""
	if shapes.size() > LEVELS_MOST:
		why = "%d levels, more than %d" % [shapes.size(), LEVELS_MOST]
	elif whole_ring > RING:
		why = "its coarsest level spans %s tiles, more than %d a side" % [whole.size, RING]
	for shape: FarLevelsFile.Level in shapes:
		if shape.side() != shapes[0].side() or shape.passes != shapes[0].passes or shape.mips != shapes[0].mips:
			why = "levels of differing sides, passes or mips"
	if not why.is_empty():
		push_error("FarLevelsWindow: %s holds no far levels to draw: %s (%s)" % [folder, why, FarLevelsFile.WRITER])
		return null
	var passes: int = shapes[0].passes
	var window := FarLevelsWindow.new()
	window.file = read
	window.decode = not RenderingServer.has_os_feature("s3tc")
	var blank := Image.create_empty(shapes[0].side(), shapes[0].side(), true, Image.FORMAT_RGBA8 if window.decode else FarLevelsFile.PIXELS)
	var layers: int = 0
	var sizes: Array[int] = []
	for level: int in range(shapes.size()):
		sizes.append(whole_ring if level == shapes.size() - 1 else RING)
		layers += sizes[level] * sizes[level] * passes
	window.texture = TileRing.blank_array(blank, layers)
	var base: int = 0
	for level: int in range(shapes.size()):
		window.rings.append(TileRing.new(sizes[level], window.texture, base, passes, window.has_at.bind(level), window.read_at.bind(level)))
		base += sizes[level] * sizes[level] * passes
	var coarsest: TileRing = window.rings[shapes.size() - 1]
	coarsest.follow(whole.position)
	coarsest.fill()
	return window

static func whole_tiles(tiles: Array[Vector2i]) -> Rect2i:
	if tiles.is_empty():
		return Rect2i()
	var low: Vector2i = tiles[0]
	var high: Vector2i = tiles[0]
	for tile: Vector2i in tiles:
		low = low.min(tile)
		high = high.max(tile)
	return Rect2i(low, high - low + Vector2i.ONE)

func has_at(at: Vector2i, level: int) -> bool:
	return file.has(level, at)

func read_at(at: Vector2i, level: int) -> Array[Image]:
	var images: Array[Image] = file.tile(level, at)
	if decode:
		for image: Image in images:
			image.decompress()
	return images

func follow(centre: Vector2, world_origin: Vector2) -> void:
	var at: Vector2 = centre + GroundFieldWindow.offset_of(world_origin)
	var streamed: int = rings.size() - 1
	for level: int in range(streamed):
		rings[level].follow(file.tile_of(level, at) - Vector2i(RING / 2, RING / 2))
	for level: int in range(streamed):
		if rings[level].busy() or not rings[level].settled_all():
			rings[level].step(file.tile_of(level, at))
			return

func key() -> String:
	var words: PackedStringArray = []
	for each: TileRing in rings:
		words.append("%s/%d" % [each.first, each.held])
	return " ".join(words)

func bind(material: ShaderMaterial) -> void:
	var first := PackedVector2Array()
	var held := PackedInt32Array()
	var shape := PackedVector4Array()
	var size := PackedInt32Array()
	var shapes: Array[FarLevelsFile.Level] = file.levels()
	for level: int in range(LEVELS_MOST):
		var on: bool = level < rings.size() and rings[level].first != TileRing.UNSET
		first.append(Vector2(rings[level].first) if on else Vector2.ZERO)
		held.append(rings[level].held if on else 0)
		size.append(rings[level].ring if on else 0)
		shape.append(Vector4(shapes[level].texel, shapes[level].tile, shapes[level].apron, rings[level].base_layer) if on else Vector4.ZERO)
	material.set_shader_parameter("far_levels", texture)
	material.set_shader_parameter("far_first", first)
	material.set_shader_parameter("far_held", held)
	material.set_shader_parameter("far_tiles", size)
	material.set_shader_parameter("far_shape", shape)
	material.set_shader_parameter("far_lod_last", float(shapes[0].mips - 1))

func release() -> void:
	for each: TileRing in rings:
		each.settle()
