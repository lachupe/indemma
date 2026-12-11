# tier: fast
extends "res://tests/test_support.gd"

const WEST: int = 0
const NORTH: int = 10

func run() -> void:
	var grass: int = CoverCodecs.BASE_KINDS.find("grass")
	var wood := PackedByteArray([grass | (4 << CoverCodecs.EDGE_SHIFT), 0, 255, 0])
	var open := PackedByteArray([grass, 0, 255, 0])
	check(SideFalloff.edges_of(wood) == 4 and SideFalloff.edges_of(open) == 0, "the soft sides are read from the base texel")
	for kind: int in range(CoverCodecs.EDGE_KINDS.size()):
		var across := PackedByteArray([grass, kind << CoverCodecs.EDGE_KIND_SHIFT, 255, 0])
		check(SideFalloff.kind_of(across) == kind and SideFalloff.edges_of(across) == 0, "the edge kind rides G's top bits, no side")
		for tree: bool in [true, false]:
			check(is_equal_approx(SideFalloff.keep(0.0, kind, tree), 1.0), "all pieces stand where there is no pull")
			check(is_equal_approx(SideFalloff.keep(1.0, kind, tree), 1.0 - float(SideFalloff.row(kind)[1 if tree else 2])),
				"on the line only 1 - thin of them stand")
			check(SideFalloff.keep(0.3, kind, tree) >= SideFalloff.keep(0.6, kind, tree), "the fewer the nearer the line")
	check(SideFalloff.keep(1.0, CoverCodecs.EDGE_BRUSH, false) > SideFalloff.keep(1.0, CoverCodecs.EDGE_OPEN, false), "a brush edge keeps more undergrowth")
	check(SideFalloff.keep(1.0, CoverCodecs.EDGE_ROAD, false) > SideFalloff.keep(1.0, CoverCodecs.EDGE_ROAD, true), "a verge keeps more bushes than trees")
	var crop := PackedByteArray([CoverCodecs.CROP_FIRST | (7 << CoverCodecs.ROW_SHIFT), CoverCodecs.CROP_FIRST | (7 << CoverCodecs.ROW_SHIFT), 255, 0])
	check(SideFalloff.kind_of(crop) == CoverCodecs.EDGE_OPEN and SideFalloff.edges_of(crop) == 0, "a planted field shows open, no side")
	room_reads_the_field()
	print("Side falloff smoke: %d checks" % checks_run)
	end_test(0)

func room_reads_the_field() -> void:
	var heath: int = CoverCodecs.BASE_KINDS.find("heath")
	var cover := Image.create(4 * CoverCodecs.TEXELS_PER_CELL, 3, false, Image.FORMAT_RGBA8)
	for x: int in range(4):
		for y: int in range(3):
			var tx := PackedByteArray([heath, heath, 255, 0])
			if Vector2i(x, y) == Vector2i(1, 1):
				tx[0] |= 4 << CoverCodecs.EDGE_SHIFT
			if Vector2i(x, y) == Vector2i(2, 1):
				tx[1] |= CoverCodecs.EDGE_ROAD << CoverCodecs.EDGE_KIND_SHIFT
			for t: int in [0, CoverCodecs.REGION_TEXEL]:
				cover.set_pixel(x * CoverCodecs.TEXELS_PER_CELL + t, y, Color8(tx[0] if t == 0 else heath, tx[1] if t == 0 else heath, 255, 0))
	var folder: String = ProjectSettings.globalize_path(test_path("side_falloff_field"))
	DirAccess.make_dir_recursive_absolute(folder)
	var raw := FileAccess.open(folder.path_join("cover.raw"), FileAccess.WRITE)
	raw.store_buffer(cover.get_data())
	raw.close()
	var printed: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tests/cover_field_sample.py"), folder.path_join("cover.raw"),
		"4", "3", str(WEST), str(NORTH), folder], printed, true)
	check(code == 0, "tests/cover_field_sample.py baked the ground field (exit %d) %s" % [code, printed])
	var field: GroundFieldFile = GroundFieldFile.open(folder, JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("field.json"))))
	check(field != null, "the ground field opens")
	if field == null:
		return
	var room := SideFalloff.Room.new()
	room.field = field
	room.middle = Vector2(1.5, 1.5)
	room.west = WEST
	room.north = NORTH
	var most: Array = [0.0, CoverCodecs.EDGE_OPEN]
	for i: int in range(0, 101):
		var local := Vector3(lerpf(0.0, CoverPlan.SIZE, float(i) / 100.0), 0.0, 0.0)
		var edge: Array = room.edge_at(local)
		check(float(edge[0]) >= 0.0 and float(edge[0]) <= 1.0, "the pull is a share")
		if float(edge[0]) > float(most[0]):
			most = edge
	check(float(most[0]) > 0.9 and int(most[1]) == CoverCodecs.EDGE_ROAD, "the room meets its soft side's road in the field: %s" % [most])
	check(float(room.edge_at(Vector3(-0.45 * CoverPlan.SIZE, 0.0, -0.45 * CoverPlan.SIZE))[0]) == 0.0, "no pull in the room's far corner")
	var row: Vector2 = room.absolute(room.middle)
	var first := Vector2i(floori((row.x - GroundFieldWindow.CORNER) / GroundFieldWindow.UNIT), floori((row.y - GroundFieldWindow.CORNER) / GroundFieldWindow.UNIT))
	var pulled: int = 0
	for step: int in range(int(CoverPlan.SIZE) + 1):
		var at: Vector2i = first + Vector2i(step, 0)
		var bytes: PackedByteArray = field.point(at)
		if bytes.size() != CoverCodecs.FIELD_ALL_PICTURES * 4:
			check(false, "the field holds the room's points (%s)" % [at])
			return
		var p := Vector2(GroundFieldWindow.CORNER, GroundFieldWindow.CORNER) + Vector2(at) * GroundFieldWindow.UNIT
		check(is_equal_approx(float(field.pull_at(p)[0]), bytes[CoverCodecs.FIELD_PULL_AT] / 255.0), "on a field point the pull is the point's own")
		pulled += 1 if bytes[CoverCodecs.FIELD_PULL_AT] > 0 else 0
	check(pulled > 0, "the points toward the soft side hold a pull")
