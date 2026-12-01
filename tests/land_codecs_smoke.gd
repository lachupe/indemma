# tier: fast
extends "res://tests/test_support.gd"

# The land codecs named once (BAKE.20, bake/land_codecs.py -> LandCodecs, land_codecs.gdshaderinc): GroundHeight.split_height() gives
# the heights of tests/fixtures/land_codecs_split.json (the table tests/test_land_codecs.py makes from see_through.split_heights()), the
# water cuts of LandClasses sit between the bake's levels, BakedFile reads a spec's file and says why it cannot, and a truncated faces.bin
# or cuts.bin is reported by WorldSurface (`notes`) instead of dropped without a word.
#
#   ./run.sh --headless --script tests/land_codecs_smoke.gd

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const SettledLandScript = preload("res://src/shared/map/settled_land.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func expect(label: String, ok: bool) -> void:
	checks_run += 1
	if not ok:
		failed = true
		printerr("FAIL %s" % label)

func write_deflated(path: String, bytes: PackedByteArray) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes.compress(FileAccess.COMPRESSION_DEFLATE))
	file.close()

func run() -> void:
	var fixture: Dictionary = JsonFile.read("res://tests/fixtures/land_codecs_split.json") as Dictionary
	var corners := PackedFloat32Array()
	for value: Variant in fixture["corners"]:
		corners.append(float(value))
	var points: Array = fixture["points"]
	var compared: int = 0
	var worst: float = 0.0
	for row: Dictionary in fixture["cases"]:
		var bits: Array = row["b"]
		var heights: Array = row["h"]
		for n: int in range(points.size()):
			if heights[n] == null:
				continue
			var at: Array = points[n]
			var got: float = GroundHeight.split_height(corners, int(bits[0]), int(bits[1]), int(bits[2]), Vector2(float(at[0]), float(at[1])), true)
			worst = maxf(worst, absf(got - float(heights[n])))
			compared += 1
	expect("split_height agrees with the fixture (worst %f over %d)" % [worst, compared], compared > 300 and worst < 0.0005)
	for b: int in [0, 1, 2, 3, 21, 255]:
		expect("east_crossing %d" % b, is_equal_approx(LandCodecs.east_crossing(b), (float((b >> 2) & 7) + 0.5) / 8.0))
		expect("south_crossing %d" % b, is_equal_approx(LandCodecs.south_crossing(b), (float((b >> 5) & 7) + 0.5) / 8.0))
	for family: int in range(5):
		for variant: int in range(4):
			var g: int = LandCodecs.FAMILY_STEP * family + LandCodecs.VARIANT_STEP * variant + LandCodecs.FACE_BIAS
			expect("faces byte %d.%d" % [family, variant], LandCodecs.family_of(g) == family and LandCodecs.variant_of(g) == variant)
	var river := Color(0.0, 0.0, LandCodecs.WATER_RIVER, 0.0)
	var sea := Color(0.0, 0.0, LandCodecs.WATER_SEA, 0.0)
	var land := Color(0.0, 0.0, 0.0, 0.0)
	expect("a river is water, not the sea", LandClasses.is_water(river) and not LandClasses.is_sea(river) and LandClasses.is_boat_water(river))
	expect("the sea is water and the sea", LandClasses.is_water(sea) and LandClasses.is_sea(sea))
	expect("land is land", LandClasses.is_land(land) and not LandClasses.is_water(land) and not LandClasses.is_boat_water(land))
	expect("a settled footprint's water is the bake's river", LandClasses.river_value() == river and SettledLandScript.ground_class("WATER") == river)
	expect("forest band's water cut is the named one", is_equal_approx(ForestBand.WATER_CLASS, LandCodecs.READ_BAND))
	# BakedFile and a truncated file
	var folder: String = test_path("land_codecs_smoke")
	DirAccess.make_dir_recursive_absolute(folder)
	var raw := PackedByteArray()
	raw.resize(4 * 3 * 2)
	for i: int in range(raw.size()):
		raw[i] = i
	write_deflated(folder.path_join("faces.bin"), raw)
	var spec: Dictionary = {"file": "faces.bin", "width": 4, "height": 3}
	var read: Dictionary = BakedFile.read(folder, spec, BakedFile.RG8)
	expect("BakedFile reads a spec's file", read["image"] != null and (read["image"] as Image).get_size() == Vector2i(4, 3) and (read["image"] as Image).get_data() == raw)
	var wrong: Dictionary = BakedFile.read(folder, {"file": "faces.bin", "width": 5, "height": 3}, BakedFile.RG8)
	expect("a spec that does not fit gives a reason", wrong["image"] == null and not str(wrong["reason"]).is_empty())
	var other: Dictionary = BakedFile.read(folder, {"file": "faces.bin", "width": 4, "height": 3, "format": "RGBA8, deflated"}, BakedFile.RG8)
	expect("a spec that names another format is refused", other["image"] == null and str(other["reason"]).contains("RGBA8"))
	var named: Dictionary = BakedFile.read(folder, {"file": "faces.bin", "width": 4, "height": 3, "format": "RG8"}, BakedFile.RG8)
	expect("a spec that names the format reads", named["image"] != null)
	var missing: Dictionary = BakedFile.read(folder, {"file": "none.bin", "width": 4, "height": 3}, BakedFile.RG8)
	expect("a missing file gives a reason", missing["image"] == null and str(missing["reason"]).contains("none.bin"))
	var surface := WorldSurfaceScript.new()
	surface.surface_info = {"faces": spec}
	surface.load_faces(folder)
	expect("a good faces.bin loads with no note", surface.notes.is_empty() and surface.has_faces())
	var truncated: PackedByteArray = raw.compress(FileAccess.COMPRESSION_DEFLATE).slice(0, 6)
	var file: FileAccess = FileAccess.open(folder.path_join("faces.bin"), FileAccess.WRITE)
	file.store_buffer(truncated)
	file.close()
	surface = WorldSurfaceScript.new()
	surface.surface_info = {"faces": spec}
	surface.load_faces(folder)
	expect("a truncated faces.bin is reported, not dropped silently", not surface.has_faces() and surface.notes.size() == 1 and surface.error.is_empty())
	print("land_codecs_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
