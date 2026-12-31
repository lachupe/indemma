class_name HouseDraft
extends RefCounted
const LapSpy_house_draft = preload("res://tools/lap_spy.gd")

var anchor: String
var targets: Array[Dictionary] = []
var fitted: String = ""
var only_shown: bool
var use := WindowLight.Use.HOME
var stock: HouseKitParts.Stock
var pour: HouseKitCrown.Pour
var panes: HouseKitCrown.Panes
var laid: bool = false
var task: int = -1
var lay_scale: float = 1.0
var meshes_ahead: bool = false


func _init(name: String, plans: Array[Dictionary], shown: bool, at_hand: bool = false) -> void:
	LapSpy_house_draft.lap("house_draft:19")
	anchor = name
	LapSpy_house_draft.lap("house_draft:20")
	targets = plans
	LapSpy_house_draft.lap("house_draft:21")
	only_shown = shown
	LapSpy_house_draft.lap("house_draft:22")
	stock = HouseKitParts.Stock.new(at_hand)


static func wanted(roof: MapRoof) -> HouseDraft:
	LapSpy_house_draft.lap("house_draft:26")
	if roof.covered_cells.is_empty():
		LapSpy_house_draft.lap("house_draft:27")
		return null
	LapSpy_house_draft.lap("house_draft:28")
	var none: Array[Dictionary] = []
	LapSpy_house_draft.lap("house_draft:29")
	if roof.covering == "turf":
		LapSpy_house_draft.lap("house_draft:30")
		if not roof.model_over or not HouseKitCrown.is_plan(roof.named_model):
			LapSpy_house_draft.lap("house_draft:31")
			return null
		LapSpy_house_draft.lap("house_draft:32")
		var house := HouseDraft.new(roof.anchor_id, none, false)
		LapSpy_house_draft.lap("house_draft:33")
		house.fitted = roof.named_model
		LapSpy_house_draft.lap("house_draft:34")
		house.use = WindowLight.use_of(roof.map_catalogue, HouseKitCrown.house_under(roof, roof.anchor_id))
		LapSpy_house_draft.lap("house_draft:35")
		return house
	LapSpy_house_draft.lap("house_draft:36")
	var over := HouseKitCrown.roofs_over(roof, roof.anchor_id)
	LapSpy_house_draft.lap("house_draft:37")
	var plans := HouseKitCrown.plans_on(roof, roof.anchor_id, over)
	LapSpy_house_draft.lap("house_draft:38")
	return planned(roof, HouseKitRoofs.block_of(over, roof.anchor_id), plans) if not plans.is_empty() else null


static func planned(roof: MapRoof, name: String, plans: Array[Dictionary]) -> HouseDraft:
	LapSpy_house_draft.lap("house_draft:42")
	var used := used_by(roof, plans)
	LapSpy_house_draft.lap("house_draft:43")
	return HouseDraft.new(name, used, shows_only(roof, used))


static func ready_under(roof: MapRoof, name: String, plans: Array[Dictionary]) -> HouseDraft:
	LapSpy_house_draft.lap("house_draft:47")
	var used := used_by(roof, plans)
	LapSpy_house_draft.lap("house_draft:48")
	return ready_for(roof.draft, name, used, shows_only(roof, used))


static func shows_only(roof: MapRoof, plans: Array[Dictionary]) -> bool:
	LapSpy_house_draft.lap("house_draft:52")
	return not HouseKitRoofs.stays_inside(roof, plans)


static func of_shell(path: String, name: String) -> HouseDraft:
	LapSpy_house_draft.lap("house_draft:56")
	var none: Array[Dictionary] = []
	LapSpy_house_draft.lap("house_draft:57")
	var made := HouseDraft.new(name, none, false)
	LapSpy_house_draft.lap("house_draft:58")
	made.fitted = path
	LapSpy_house_draft.lap("house_draft:59")
	return made


static func ready_for(held: HouseDraft, name: String, plans: Array[Dictionary], shown: bool) -> HouseDraft:
	LapSpy_house_draft.lap("house_draft:63")
	if held != null and held.ready() and held.anchor == name and held.only_shown == shown and held.targets == plans:
		LapSpy_house_draft.lap("house_draft:64")
		return held
	LapSpy_house_draft.lap("house_draft:65")
	var made := HouseDraft.new(name, plans, shown, true)
	LapSpy_house_draft.lap("house_draft:66")
	made.lay()
	LapSpy_house_draft.lap("house_draft:67")
	made.laid = true
	LapSpy_house_draft.lap("house_draft:68")
	return made


static func used_as(plans: Array[Dictionary], told: WindowLight.Use) -> Array[Dictionary]:
	LapSpy_house_draft.lap("house_draft:72")
	var marked: Array[Dictionary] = []
	LapSpy_house_draft.lap("house_draft:73")
	for entry: Dictionary in plans:
		LapSpy_house_draft.lap("house_draft:74")
		marked.append(entry if told == WindowLight.Use.HOME else entry.merged({"use": told}))
	LapSpy_house_draft.lap("house_draft:75")
	return marked


static func used_by(roof: MapRoof, plans: Array[Dictionary]) -> Array[Dictionary]:
	LapSpy_house_draft.lap("house_draft:79")
	var marked: Array[Dictionary] = []
	LapSpy_house_draft.lap("house_draft:80")
	var under := HouseKitCrown.house_under(roof, roof.anchor_id)
	LapSpy_house_draft.lap("house_draft:81")
	for entry: Dictionary in plans:
		LapSpy_house_draft.lap("house_draft:82")
		var own := TypedRead.arr(TypedRead.dict(entry, "crown"), "rooms")
		LapSpy_house_draft.lap("house_draft:83")
		marked.append_array(used_as([entry], WindowLight.use_of(roof.map_catalogue, under if own.is_empty() else own)))
	LapSpy_house_draft.lap("house_draft:84")
	return marked


func lay() -> void:
	LapSpy_house_draft.lap("house_draft:88")
	if targets.is_empty() and not fitted.is_empty():
		LapSpy_house_draft.lap("house_draft:89")
		targets = used_as(HouseKitCrown.plan_walls(TypedRead.dict_of(JsonFile.fixed(fitted))), use)
	LapSpy_house_draft.lap("house_draft:90")
	pour = HouseKitCrown.Pour.new(only_shown)
	LapSpy_house_draft.lap("house_draft:91")
	pour.lod_scale = lay_scale
	LapSpy_house_draft.lap("house_draft:92")
	panes = HouseKitCrown.Panes.new(anchor, false)
	LapSpy_house_draft.lap("house_draft:93")
	for entry: Dictionary in targets:
		LapSpy_house_draft.lap("house_draft:94")
		var shift: Vector3 = entry["shift"]
		LapSpy_house_draft.lap("house_draft:95")
		var wanted: WindowLight.Use = entry.get("use", WindowLight.Use.HOME)
		LapSpy_house_draft.lap("house_draft:96")
		panes.lodge(TypedRead.dict(entry, "crown"), "%s|%d|%d" % [anchor, roundi(shift.x), roundi(shift.z)], wanted)
		LapSpy_house_draft.lap("house_draft:97")
		pour.beside = TypedRead.flag(entry, HouseKitCrown.BESIDE)
		LapSpy_house_draft.lap("house_draft:98")
		HouseKitCrown.append_plan(TypedRead.dict(entry, "crown"), shift, pour, pour, panes, null, stock)
	LapSpy_house_draft.lap("house_draft:99")
	if stock.complete():
		LapSpy_house_draft.lap("house_draft:100")
		pour.press()
		LapSpy_house_draft.lap("house_draft:101")
		if meshes_ahead:
			LapSpy_house_draft.lap("house_draft:102")
			for key: String in pour.kinds:
				LapSpy_house_draft.lap("house_draft:103")
				pour.mesh_of(key)


func ready() -> bool:
	LapSpy_house_draft.lap("house_draft:107")
	return laid and pour.meshes.size() == pour.kinds.size()


func step(until: int) -> bool:
	LapSpy_house_draft.lap("house_draft:111")
	if task >= 0:
		LapSpy_house_draft.lap("house_draft:112")
		if not Workers.is_done(task):
			LapSpy_house_draft.lap("house_draft:113")
			return false
		LapSpy_house_draft.lap("house_draft:114")
		finish_task()
		LapSpy_house_draft.lap("house_draft:115")
		laid = stock.complete()
	LapSpy_house_draft.lap("house_draft:116")
	while not ready():
		LapSpy_house_draft.lap("house_draft:117")
		if laid:
			LapSpy_house_draft.lap("house_draft:118")
			var key: String = pour.kinds.keys()[pour.meshes.size()]
			LapSpy_house_draft.lap("house_draft:119")
			pour.mesh_of(key)
			LapSpy_house_draft.lap("house_draft:120")
			pour.material_of(key)
		elif not stock.files_there():
			LapSpy_house_draft.lap("house_draft:122")
			return false
		else:
			LapSpy_house_draft.lap("house_draft:124")
			start()
			LapSpy_house_draft.lap("house_draft:125")
			return false
		LapSpy_house_draft.lap("house_draft:126")
		if Time.get_ticks_usec() >= until:
			LapSpy_house_draft.lap("house_draft:127")
			break
	LapSpy_house_draft.lap("house_draft:128")
	return ready()


func supply_and_lay() -> void:
	LapSpy_house_draft.lap("house_draft:132")
	stock.supply_all()
	LapSpy_house_draft.lap("house_draft:133")
	lay()


func start() -> void:
	LapSpy_house_draft.lap("house_draft:137")
	var own := self
	LapSpy_house_draft.lap("house_draft:138")
	task = Workers.start(func() -> void: own.supply_and_lay(), null, true, "House draft")


func finish_task() -> void:
	LapSpy_house_draft.lap("house_draft:142")
	Workers.wait(task)
	LapSpy_house_draft.lap("house_draft:143")
	Workers.forget(task)
	LapSpy_house_draft.lap("house_draft:144")
	task = -1
