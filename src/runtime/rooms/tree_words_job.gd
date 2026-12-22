class_name TreeWordsJob
extends PlanJob

var catalogue: MapCatalogue = null
var id: String = ""
var items: Array = []
var made: bool = false

static func plan(view: MapRoomView, map: MapCatalogue, look: Dictionary) -> void:
	var listed: Array = look.get("baked_props", [])
	if not listed.any(TreeWords.is_one):
		return
	var job := TreeWordsJob.new()
	job.catalogue = map
	job.id = view.id
	job.items = listed
	RoomPlans.plan(view, job)

func deferrable(_plans: RoomPlans) -> bool:
	return not items.all(func(item: Dictionary) -> bool: return TreeWords.known(catalogue, id, item))

func compute(_frozen: bool) -> void:
	for item: Dictionary in items:
		TreeWords.of(catalogue, id, item)
		if TreeWords.is_one(item):
			for quote: String in TreeWords.merged_quotes(item):
				TreeWords.of(catalogue, id, item.merged(TreeWords.voiced(quote), true))
	made = true

func usable() -> bool:
	return made

func reset(_kit: Dictionary) -> PlanJob:
	var again := TreeWordsJob.new()
	again.catalogue = catalogue
	again.id = id
	again.items = items
	return again
