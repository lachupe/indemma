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
	var parts: PackedStringArray = question.split("|")
	if parts.size() != 4 or parts[0] != LandAsk.FACE or not parts[2].is_valid_int() or not catalogue.rooms.has(parts[1]):
		return null
	return MapPresentation.raised_face(catalogue, parts[1], int(parts[2]), catalogue.layout)
