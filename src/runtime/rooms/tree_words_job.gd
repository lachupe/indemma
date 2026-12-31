class_name TreeWordsJob
extends PlanJob
const LapSpy = preload("res://tools/lap_spy.gd")

var catalogue: MapCatalogue = null
var id: String = ""
var items: Array = []
var made: bool = false

static func plan(view: MapRoomView, map: MapCatalogue, look: Dictionary) -> void:
	LapSpy.lap("tree_words_job:10")
	var listed: Array = look.get("baked_props", [])
	LapSpy.lap("tree_words_job:11")
	if not listed.any(TreeWords.is_one) or listed.all(func(item: Dictionary) -> bool: return TreeWords.known(map, view.id, item)):
		LapSpy.lap("tree_words_job:12")
		return
	LapSpy.lap("tree_words_job:13")
	var job := TreeWordsJob.new()
	LapSpy.lap("tree_words_job:14")
	job.catalogue = map
	LapSpy.lap("tree_words_job:15")
	job.id = view.id
	LapSpy.lap("tree_words_job:16")
	job.items = listed
	LapSpy.lap("tree_words_job:17")
	RoomPlans.plan(view, job)

func compute(_frozen: bool) -> void:
	LapSpy.lap("tree_words_job:20")
	for item: Dictionary in items:
		LapSpy.lap("tree_words_job:21")
		TreeWords.of(catalogue, id, item)
		LapSpy.lap("tree_words_job:22")
		if TreeWords.is_one(item):
			LapSpy.lap("tree_words_job:23")
			for quote: String in TreeWords.merged_quotes(item):
				LapSpy.lap("tree_words_job:24")
				TreeWords.of(catalogue, id, item.merged(TreeWords.voiced(quote), true))
	LapSpy.lap("tree_words_job:25")
	made = true

func usable() -> bool:
	LapSpy.lap("tree_words_job:28")
	return made

func reset(_kit: Dictionary) -> PlanJob:
	LapSpy.lap("tree_words_job:31")
	var again := TreeWordsJob.new()
	LapSpy.lap("tree_words_job:32")
	again.catalogue = catalogue
	LapSpy.lap("tree_words_job:33")
	again.id = id
	LapSpy.lap("tree_words_job:34")
	again.items = items
	LapSpy.lap("tree_words_job:35")
	return again
