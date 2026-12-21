# tier: fast
extends "res://tests/test_support.gd"

const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
const FIELD_TILE: int = 256
const CELL: int = 16

var failed: bool = false

static func le32(value: int) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(4)
	bytes.encode_u32(0, value)
	return bytes

static func le64(value: int) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_u64(0, value)
	return bytes

func run() -> void:
	var units: float = LandBakeScript.LEVEL_UNITS[LandBakeScript.NEAR_LEVELS - 1]
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var texels: int = LandBakeScript.DETAIL_TEXELS[detail]
		var step: float = units * float(LandBakeScript.CHUNK) / float(texels)
		var worst: int = 0
		for k: int in range(-200, 200):
			for cells: int in range(FIELD_TILE / CELL):
				var needed: int = GroundFieldWindow.tiles_needed(float(k) * step, units, GroundFieldWindow.REACH, float(cells * CELL), FIELD_TILE)
				worst = maxi(worst, needed)
		check(worst <= GroundFieldWindow.RING, "Land detail %s: level %d at a lattice origin needs %d field tiles an axis, the ring holds %d" % [
			detail, LandBakeScript.NEAR_LEVELS - 1, worst, GroundFieldWindow.RING])
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var step: float = units * float(LandBakeScript.CHUNK) / float(LandBakeScript.DETAIL_TEXELS[detail])
		for k: int in range(-40, 40):
			var origin: float = float(k) * step
			var first: int = GroundFieldWindow.tile_span(origin, origin, 0.0, GroundFieldWindow.REACH, FIELD_TILE).x
			var span: Vector2i = GroundFieldWindow.tile_span(origin, origin + units, 0.0, GroundFieldWindow.REACH, FIELD_TILE)
			check(span.x == first and span.y < first + GroundFieldWindow.RING, "the ring anchored on the level's origin holds the level (%s, %f)" % [detail, origin])
	var side: int = 4
	var folder: String = ProjectSettings.globalize_path(test_path("ground_field_window_format"))
	DirAccess.make_dir_recursive_absolute(folder)
	var images: Array[Image] = []
	for picture: int in range(CoverCodecs.FIELD_ALL_PICTURES):
		var image := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
		image.fill(Color8(picture * 35, 11, 7, 255))
		images.append(image)
	var raw := PackedByteArray()
	for image: Image in images:
		raw.append_array(image.get_data())
	var blob: PackedByteArray = raw.compress(FileAccess.COMPRESSION_DEFLATE)
	var tile_at := Vector2i(GroundFieldWindow.tile_span(0.0, 0.0, 0.0, 0.0, side).x,
		GroundFieldWindow.tile_span(0.0, 0.0, 0.0, 0.0, side).x)
	var head := PackedByteArray()
	head.append_array("GFLD".to_ascii_buffer())
	head.append_array(le32(3))
	head.append_array(le32(side))
	head.append_array(le32(CoverCodecs.FIELD_ALL_PICTURES * 4))
	head.append_array(le32(1))
	var directory := PackedByteArray()
	directory.append_array(le32(tile_at.x))
	directory.append_array(le32(tile_at.y))
	directory.append_array(le64(head.size() + 20))
	directory.append_array(le32(blob.size()))
	var file := FileAccess.open(folder.path_join("field.bin"), FileAccess.WRITE)
	file.store_buffer(head)
	file.store_buffer(directory)
	file.store_buffer(blob)
	file.close()
	var spec: Dictionary = {"file": "field.bin", "tile": side, "bytes": CoverCodecs.FIELD_ALL_PICTURES * 4, "version": 3,
		"layers": CoverCodecs.FIELD_ALL_PICTURES}
	check_eq(CoverCodecs.FIELD_GRASS_AT, CoverCodecs.FIELD_GRASS_PICTURE * 4, "the grass picture holds the grass bytes")
	check_eq(CoverCodecs.FIELD_NEAR_PICTURES, CoverCodecs.FIELD_GRASS_PICTURE + 1, "near tiles add the grass picture to the far pictures")
	check(CoverCodecs.FIELD_PICTURES < CoverCodecs.FIELD_NEAR_PICTURES, "far keeps its smaller picture stride")
	var read: GroundFieldFile = GroundFieldFile.open(folder, spec)
	check(read != null, "a seven-picture field opens unchanged")
	if read != null:
		var all: Array[Image] = read.tile(tile_at)
		var near: Array[Image] = read.drawn_tile(tile_at)
		check_eq(all.size(), CoverCodecs.FIELD_ALL_PICTURES, "the file still holds all seven pictures")
		check_eq(near.size(), CoverCodecs.FIELD_NEAR_PICTURES, "near reads the five far pictures and the grass picture")
		var same: bool = true
		for n: int in range(CoverCodecs.FIELD_NEAR_PICTURES):
			same = same and near[n].get_data() == all[n].get_data()
		check(same, "near tiles keep the far pictures' bytes")
		var grass_pixel: Color = near[CoverCodecs.FIELD_GRASS_PICTURE].get_pixel(0, 0)
		check(is_equal_approx(grass_pixel.r, float(CoverCodecs.FIELD_GRASS_PICTURE * 35) / 255.0),
			"the sixth picture is the grass picture")
		var point: PackedByteArray = read.point(tile_at * side)
		check_eq(point.size(), CoverCodecs.FIELD_ALL_PICTURES * 4, "a file point keeps all seven pictures' bytes")
		check_eq(point[CoverCodecs.FIELD_GRASS_AT], CoverCodecs.FIELD_GRASS_PICTURE * 35, "the grass bytes stay in their picture")
		check_eq(point[CoverCodecs.FIELD_GRASS_AT + 3], 255, "the grass weight stays the grass picture's alpha")
		var window: GroundFieldWindow = GroundFieldWindow.open(folder, spec)
		check(window != null, "a ground field window opens the seven-picture field")
		if window != null:
			check_eq(window.tiles.pictures, CoverCodecs.FIELD_NEAR_PICTURES, "the near tile ring holds six pictures a tile")
			check_eq(window.tiles.texture.get_layers(), GroundFieldWindow.RING * GroundFieldWindow.RING * CoverCodecs.FIELD_NEAR_PICTURES,
				"the near texture array holds every tile's near pictures")
			window.follow(Vector2.ZERO, Vector2.ZERO)
			window.tiles.fill()
			check(window.tiles.holds(tile_at), "the near ring settles the grass picture with its tile")
			var material := ShaderMaterial.new()
			window.bind(material)
			check_eq(int(material.get_shader_parameter("field_pictures")), CoverCodecs.FIELD_NEAR_PICTURES,
				"near binding gives the shader its six-picture stride")
			var far := ShaderMaterial.new()
			LandBind.field(far, window.tiles.texture, window.tiles.first, window.tiles.held, GroundFieldFile.UNIT,
				Vector2(GroundFieldFile.CORNER, GroundFieldFile.CORNER))
			check_eq(int(far.get_shader_parameter("field_pictures")), CoverCodecs.FIELD_PICTURES,
				"the default binding keeps the far five-picture stride")
	end_test(1 if failed else 0)
