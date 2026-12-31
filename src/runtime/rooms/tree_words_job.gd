class_name TreeWordsJob
extends PlanJob
const LapSpy_tree_words_job = preload("res://tools/lap_spy.gd")

var catalogue: MapCatalogue = null
var id: String = ""
var items: Array = []
var made: bool = false

static func plan(view: MapRoomView, map: MapCatalogue, look: Dictionary) -> void:
	LapSpy_tree_words_job.lap("tree_words_job:10")
	var listed: Array = look.get("baked_props", [])
	LapSpy_tree_words_job.lap("tree_words_job:11")
	if not listed.any(TreeWords.is_one) or listed.all(func(item: Dictionary) -> bool: return TreeWords.known(map, view.id, item)):
		LapSpy_tree_words_job.lap("tree_words_job:12")
		return
	LapSpy_tree_words_job.lap("tree_words_job:13")
	var job := TreeWordsJob.new()
	LapSpy_tree_words_job.lap("tree_words_job:14")
	job.catalogue = map
	LapSpy_tree_words_job.lap("tree_words_job:15")
	job.id = view.id
	LapSpy_tree_words_job.lap("tree_words_job:16")
	job.items = listed
	LapSpy_tree_words_job.lap("tree_words_job:17")
	RoomPlans.plan(view, job)

func compute(_frozen: bool) -> void:
	LapSpy_tree_words_job.lap("tree_words_job:20")
	for item: Dictionary in items:
		LapSpy_tree_words_job.lap("tree_words_job:21")
		TreeWords.of(catalogue, id, item)
		LapSpy_tree_words_job.lap("tree_words_job:22")
		if TreeWords.is_one(item):
			LapSpy_tree_words_job.lap("tree_words_job:23")
			for quote: String in TreeWords.merged_quotes(item):
				LapSpy_tree_words_job.lap("tree_words_job:24")
				TreeWords.of(catalogue, id, item.merged(TreeWords.voiced(quote), true))
	LapSpy_tree_words_job.lap("tree_words_job:25")
	made = true

func usable() -> bool:
	LapSpy_tree_words_job.lap("tree_words_job:28")
	return made

func reset(_kit: Dictionary) -> PlanJob:
	LapSpy_tree_words_job.lap("tree_words_job:31")
	var again := TreeWordsJob.new()
	LapSpy_tree_words_job.lap("tree_words_job:32")
	again.catalogue = catalogue
	LapSpy_tree_words_job.lap("tree_words_job:33")
	again.id = id
	LapSpy_tree_words_job.lap("tree_words_job:34")
	again.items = items
	LapSpy_tree_words_job.lap("tree_words_job:35")
	return again
