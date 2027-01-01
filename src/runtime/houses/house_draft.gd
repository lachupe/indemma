class_name HouseDraft
extends RefCounted

var anchor: String
var targets: Array[Dictionary] = []
var fitted: String = ""
var only_shown: bool
var use := WindowLight.Use.HOME
var stock: HouseKitParts.Stock
var pour: HouseKitCrown.Pour
var foot: HouseKitCrown.Pour
var portal: bool = false
var panes: HouseKitCrown.Panes
var laid: bool = false
var task: int = -1
var lay_scale: float = 1.0
var meshes_ahead: bool = false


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
		house.use = WindowLight.use_of(roof.map_catalogue, HouseKitCrown.house_under(roof, roof.anchor_id))
		var plan := HouseKitCrown.front_shut(roof.map_catalogue, TypedRead.dict_of(JsonFile.fixed(roof.named_model)), TypedRead.arr(roof.house, "front"))
		house.targets = used_as(HouseKitCrown.plan_walls(plan), house.use)
		return house
	var over := HouseKitCrown.roofs_over(roof, roof.anchor_id)
	var plans := HouseKitCrown.plans_on(roof, roof.anchor_id, over)
	return planned(roof, HouseKitRoofs.block_of(over, roof.anchor_id), plans) if not plans.is_empty() else null


static func planned(roof: MapRoof, name: String, plans: Array[Dictionary]) -> HouseDraft:
	var used := used_by(roof, plans)
	return HouseDraft.new(name, used, shows_only(roof, used))


static func ready_under(roof: MapRoof, name: String, plans: Array[Dictionary]) -> HouseDraft:
	var used := used_by(roof, plans)
	return ready_for(roof.draft, name, used, shows_only(roof, used))


static func shows_only(roof: MapRoof, plans: Array[Dictionary]) -> bool:
	return not HouseKitRoofs.stays_inside(roof, plans)


static func of_shell(path: String, name: String) -> HouseDraft:
	var none: Array[Dictionary] = []
	var made := HouseDraft.new(name, none, false)
	made.fitted = path
	return made


static func of_portal(space_id: String, src: Dictionary, at_hand: bool = false) -> HouseDraft:
	var plans: Array[Dictionary] = [{"crown": src, "shift": Vector3.ZERO}]
	var made := HouseDraft.new(space_id, plans, false, at_hand)
	made.portal = true
	return made


static func portal_ready(held: HouseDraft, space_id: String, src: Dictionary) -> HouseDraft:
	var made := of_portal(space_id, src, true)
	if held != null and held.portal and held.ready() and held.anchor == space_id and held.targets == made.targets:
		return held
	made.lay()
	made.laid = true
	return made


static func ready_for(held: HouseDraft, name: String, plans: Array[Dictionary], shown: bool) -> HouseDraft:
	if held != null and held.ready() and held.anchor == name and held.only_shown == shown and held.targets == plans:
		return held
	var made := HouseDraft.new(name, plans, shown, true)
	made.lay()
	made.laid = true
	return made


static func used_as(plans: Array[Dictionary], told: WindowLight.Use) -> Array[Dictionary]:
	var marked: Array[Dictionary] = []
	for entry: Dictionary in plans:
		marked.append(entry if told == WindowLight.Use.HOME else entry.merged({"use": told}))
	return marked


static func used_by(roof: MapRoof, plans: Array[Dictionary]) -> Array[Dictionary]:
	var marked: Array[Dictionary] = []
	var under := HouseKitCrown.house_under(roof, roof.anchor_id)
	for entry: Dictionary in plans:
		var own := TypedRead.arr(TypedRead.dict(entry, "crown"), "rooms")
		marked.append_array(used_as([entry], WindowLight.use_of(roof.map_catalogue, under if own.is_empty() else own)))
	return marked


func lay() -> void:
	if targets.is_empty() and not fitted.is_empty():
		targets = used_as(HouseKitCrown.plan_walls(TypedRead.dict_of(JsonFile.fixed(fitted))), use)
	pour = HouseKitCrown.Pour.new(only_shown)
	pour.lod_scale = lay_scale
	foot = HouseKitCrown.Pour.new(only_shown) if portal else pour
	panes = HouseKitCrown.Panes.new(anchor, portal)
	for entry: Dictionary in targets:
		var shift: Vector3 = entry["shift"]
		var wanted: WindowLight.Use = entry.get("use", WindowLight.Use.HOME)
		panes.lodge(TypedRead.dict(entry, "crown"), "%s|%d|%d" % [anchor, roundi(shift.x), roundi(shift.z)], wanted)
		pour.beside = TypedRead.flag(entry, HouseKitCrown.BESIDE)
		HouseKitCrown.append_plan(TypedRead.dict(entry, "crown"), shift, pour, foot, panes, not portal, stock)
	if stock.complete():
		pour.press()
		if portal:
			foot.press()
		if meshes_ahead:
			for key: String in pour.kinds:
				pour.mesh_of(key)


func ready() -> bool:
	return laid and unmade() == null


func unmade() -> HouseKitCrown.Pour:
	for held: HouseKitCrown.Pour in [pour, foot]:
		if held.meshes.size() < held.kinds.size():
			return held
	return null


func step(until: int) -> bool:
	if task >= 0:
		if not Workers.is_done(task):
			return false
		finish_task()
		laid = stock.complete()
	while not ready():
		if laid:
			var held := unmade()
			var key: String = held.kinds.keys()[held.meshes.size()]
			held.mesh_of(key)
			held.material_of(key)
		elif not stock.files_there():
			return false
		else:
			start()
			return false
		if Time.get_ticks_usec() >= until:
			break
	return ready()


func supply_and_lay() -> void:
	stock.supply_all()
	lay()


func start() -> void:
	var own := self
	task = Workers.start(func() -> void: own.supply_and_lay(), null, true, "House draft")


func let_go() -> void:
	Workers.let_go(task)
	task = -1


func finish_task() -> void:
	Workers.wait(task)
	Workers.forget(task)
	task = -1
