class_name HouseDraft
extends RefCounted

var anchor: String
var targets: Array[Dictionary] = []
var fitted: String = ""
var only_shown: bool
var stock: HouseKitParts.Stock
var pour: HouseKitCrown.Pour
var panes: HouseKitCrown.Panes
var laid: bool = false
var task: int = -1


func _init(name: String, plans: Array[Dictionary], shown: bool, at_hand: bool = false) -> void:
	anchor = name
	targets = plans
	only_shown = shown
	stock = HouseKitParts.Stock.new(at_hand)


static func wanted(roof: MapRoof) -> HouseDraft:
	if roof.covered_cells.is_empty():
		return null
	var none: Array[Dictionary] = []
	if roof.covering == "turf":
		if not roof.model_over or not HouseKitCrown.is_plan(roof.named_model):
			return null
		var house := HouseDraft.new(roof.anchor_id, none, false)
		house.fitted = roof.named_model
		return house
	var over := HouseKitCrown.roofs_over(roof, roof.anchor_id)
	var plans := over if not over.is_empty() else HouseKitCrown.crowns_on(roof, roof.anchor_id)
	return HouseDraft.new(HouseKitRoofs.block_of(over, roof.anchor_id), plans, true) if not plans.is_empty() else null


static func of_shell(path: String, name: String) -> HouseDraft:
	var none: Array[Dictionary] = []
	var made := HouseDraft.new(name, none, false)
	made.fitted = path
	return made


static func ready_for(held: HouseDraft, name: String, plans: Array[Dictionary], shown: bool) -> HouseDraft:
	if held != null and held.ready() and held.anchor == name and held.only_shown == shown and held.targets == plans:
		return held
	var made := HouseDraft.new(name, plans, shown, true)
	made.lay()
	made.laid = true
	return made


func lay() -> void:
	if targets.is_empty() and not fitted.is_empty():
		targets = HouseKitCrown.plan_walls(TypedRead.dict_of(JsonFile.fixed(fitted)))
	pour = HouseKitCrown.Pour.new(only_shown)
	panes = HouseKitCrown.Panes.new(anchor, false)
	for entry: Dictionary in targets:
		var shift: Vector3 = entry["shift"]
		HouseKitCrown._append_plan(TypedRead.dict(entry, "crown"), shift, pour, pour, panes, null, stock)
	if stock.complete():
		pour.press()


func ready() -> bool:
	return laid and pour.meshes.size() == pour.kinds.size()


func step(until: int) -> bool:
	if task >= 0:
		if not Workers.is_done(task):
			return false
		finish_task()
		laid = stock.complete()
	while not ready():
		if laid:
			var key: String = pour.kinds.keys()[pour.meshes.size()]
			pour.mesh_of(key)
			pour.material_of(key)
		elif not stock.supply():
			start()
			return false
		if Time.get_ticks_usec() >= until:
			break
	return ready()


func start() -> void:
	var own := self
	task = Workers.start(func() -> void: own.lay(), null, true, "House draft")


func finish_task() -> void:
	Workers.wait(task)
	Workers.forget(task)
	task = -1
