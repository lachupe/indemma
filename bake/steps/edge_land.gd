extends "res://bake/steps/bake_step.gd"


func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	var questions_file: String = BakeLoad.argument("questions")
	var out: String = BakeLoad.argument("out")
	if map_path.is_empty() or questions_file.is_empty() or out.is_empty():
		push_error("edge_land: --map, --questions and --out are required")
		done(2)
		return
	var questions: Variant = JSON.parse_string(FileAccess.get_file_as_string(questions_file))
	if not questions is Array:
		push_error("edge_land: %s holds no list of questions" % questions_file)
		done(2)
		return
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, false, false)
	if not laid.error.is_empty():
		push_error(laid.error)
		done(1)
		return
	var layout: MapLayout = laid.catalogue.layout
	if not layout.has_land() or layout.ground == null or layout.ground.land.surface == null:
		push_error("edge_land: no land in %s (MUME_WORLD_FINE): the answers would be the edge step's own" % BakeFolder.folder())
		done(1)
		return
	var answers: Dictionary = {}
	for question: Variant in questions:
		var answer: Variant = answer_of(laid.catalogue, str(question))
		if answer == null:
			push_error("edge_land: not a question: %s" % question)
			done(2)
			return
		answers[str(question)] = answer
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("edge_land: cannot write %s" % out)
		done(1)
		return
	file.store_string(JSON.stringify(answers, "", true))
	file.close()
	print("edge_land: %d questions answered on %s" % [answers.size(), BakeFolder.folder()])
	done(0)

static func answer_of(catalogue: MapCatalogue, question: String) -> Variant:
	var layout: MapLayout = catalogue.layout
	var parts: PackedStringArray = question.split("|")
	if parts.size() != 4 or not parts[2].is_valid_int() or not catalogue.rooms.has(parts[1]):
		return null
	var id: String = parts[1]
	var side: int = int(parts[2])
	match parts[0]:
		LandAsk.BANK:
			return LandAsk.land_bank(layout, id, side, Array(parts[3].split(",", false)))
		LandAsk.FACE:
			return MapPresentation.raised_face(catalogue, id, side, layout)
		LandAsk.LAND, LandAsk.SEA:
			var xy: PackedStringArray = parts[3].split(",")
			if xy.size() != 2:
				return null
			var cell := Vector3i(int(xy[0]), int(xy[1]), 0)
			return LandAsk.land_land_at(layout, cell) if parts[0] == LandAsk.LAND else LandAsk.land_sea_at(layout, cell)
	return null
