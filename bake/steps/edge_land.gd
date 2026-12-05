extends SceneTree

# The edges on the land (FEAT.517; the user, 2026-12-05: "Lets try to break it and make the map reproducible"): the land's answers to the
# questions the edge table's records asked (the edge step's `land_if`, LandAsk: a river's bank, the land at a water room's side, the sea at
# a shore, a raised room's face), asked of THIS bake's stage-1 land (MUME_WORLD_FINE=<stage 1's folder>) through the same LandAsk code the game asks.
# bake/transform_edge_land.py starts it and picks each record's alternative from the answers.
#
#   env MUME_WORLD_FINE=LAND ./run.sh --headless --script bake/steps/edge_land.gd -- --map=MAP.xml --questions=FILE --out=FILE
#
# --questions: a JSON list of LandAsk questions. --out: {question: answer}. Exit 0 written, 1 the map or the land would not load (no land:
# every answer would be "no land", which is the edge step's own), 2 usage.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	var questions_file: String = BakeLoad.argument("questions")
	var out: String = BakeLoad.argument("out")
	if map_path.is_empty() or questions_file.is_empty() or out.is_empty():
		push_error("edge_land: --map, --questions and --out are required")
		quit(2)
		return
	var questions: Variant = JSON.parse_string(FileAccess.get_file_as_string(questions_file))
	if not questions is Array:
		push_error("edge_land: %s holds no list of questions" % questions_file)
		quit(2)
		return
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, false, false)
	if not laid.error.is_empty():
		push_error(laid.error)
		quit(1)
		return
	var layout: MapLayout = laid.catalogue.layout
	if not layout.has_land() or layout.ground == null or layout.ground.surface == null:
		push_error("edge_land: no land in %s (MUME_WORLD_FINE): the answers would be the edge step's own" % BakeFolder.folder())
		quit(1)
		return
	var answers: Dictionary = {}
	for question: Variant in questions:
		var answer: Variant = answer_of(laid.catalogue, str(question))
		if answer == null:
			push_error("edge_land: not a question: %s" % question)
			quit(2)
			return
		answers[str(question)] = answer
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("edge_land: cannot write %s" % out)
		quit(1)
		return
	file.store_string(JSON.stringify(answers, "", true))
	file.close()
	print("edge_land: %d questions answered on %s" % [answers.size(), BakeFolder.folder()])
	quit(0)

## The land's answer to one question `kind|room|side|...` (LandAsk's own wording), null for none.
static func answer_of(catalogue: MapCatalogue, question: String) -> Variant:
	var layout: MapLayout = catalogue.layout
	# the face question's last part is its "no land" answer, not a place: the rule is asked again on this land
	var parts: PackedStringArray = question.split("|")
	if parts.size() != 4 or not parts[2].is_valid_int() or not catalogue.rooms.has(parts[1]):
		return null
	var id: String = parts[1]
	var side: int = int(parts[2])
	match parts[0]:
		LandAsk.BANK:
			return LandAsk.bank(layout, id, side, Array(parts[3].split(",", false)))
		LandAsk.FACE:
			return MapPresentation.raised_face(catalogue, id, side, layout)
		LandAsk.LAND, LandAsk.SEA:
			var xy: PackedStringArray = parts[3].split(",")
			if xy.size() != 2:
				return null
			var cell := Vector3i(int(xy[0]), int(xy[1]), 0)
			return LandAsk.land_at(layout, id, side, cell) if parts[0] == LandAsk.LAND else LandAsk.sea_at(layout, id, side, cell)
	return null
