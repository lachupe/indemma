extends SceneTree


func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	var questions_file: String = BakeLoad.argument("questions")
	var out: String = BakeLoad.argument("out")
	if map_path.is_empty() or questions_file.is_empty() or out.is_empty():
		push_error("edge_land_parity: --map, --questions and --out are required")
		quit(2)
		return
	var questions: Variant = JSON.parse_string(FileAccess.get_file_as_string(questions_file))
	if not questions is Array:
		push_error("edge_land_parity: %s holds no list of questions" % questions_file)
		quit(2)
		return
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, false, false)
	if not laid.error.is_empty():
		push_error(laid.error)
		quit(1)
		return
	var layout: MapLayout = laid.catalogue.layout
	if not layout.has_land() or layout.ground == null or layout.ground.land.surface == null:
		push_error("edge_land_parity: no land in %s (MUME_WORLD_FINE)" % BakeFolder.folder())
		quit(1)
		return
	var answers: Dictionary = {}
	for question: Variant in questions:
		var parts: PackedStringArray = str(question).split("|")
		if parts.size() != 4 or not parts[2].is_valid_int():
			continue
		var side: int = int(parts[2])
		match parts[0]:
			LandAsk.BANK:
				answers[str(question)] = LandAsk.land_bank(layout, parts[1], side, Array(parts[3].split(",", false)))
			LandAsk.LAND, LandAsk.SEA:
				var xy: PackedStringArray = parts[3].split(",")
				var cell := Vector3i(int(xy[0]), int(xy[1]), 0)
				answers[str(question)] = LandAsk.land_land_at(layout, cell) if parts[0] == LandAsk.LAND else LandAsk.land_sea_at(layout, cell)
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("edge_land_parity: cannot write %s" % out)
		quit(1)
		return
	file.store_string(JSON.stringify(answers, "", true))
	file.close()
	print("edge_land_parity: %d answers of the GDScript land readers on %s" % [answers.size(), BakeFolder.folder()])
	quit(0)
