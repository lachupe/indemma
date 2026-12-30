class_name HouseFrames
extends RefCounted

const POUR: StringName = &"house_frame_pour"

var drafted: int = 0
var made_here: int = 0
var late: int = 0
var kept: int = 0
var _drafts: Dictionary[Array, HouseDraft] = {}
var _drawn: Dictionary[Array, WeakRef] = {}
var _shelf := HouseKitParts.Stock.new()
var _to_shelve: Array[String] = HouseKitParts.files()


static func key_of(finish: Dictionary, rows: Array, centre: Vector3) -> Array:
	var offset := TypedRead.arr(finish, "offset")
	var shift := centre - Vector3(TypedRead.num_of(offset[0]), 0.0, -TypedRead.num_of(offset[1])) * Grid.SIZE
	return [shift, TypedRead.dict(finish, "plan").get("family", ""), rows]


static func draft_of(key: Array, at_hand: bool) -> HouseDraft:
	var plans: Array[Dictionary] = [{"crown": {"placements": key[2], "family": key[1]}, "shift": key[0]}]
	return HouseDraft.new("", plans, true, at_hand)


func order(finish: Dictionary, rows: Array, centre: Vector3) -> void:
	FrameBudget.begin(&"z.order")
	x_order(finish, rows, centre)
	FrameBudget.end(&"z.order")

func x_order(finish: Dictionary, rows: Array, centre: Vector3) -> void:
	if rows.is_empty():
		return
	var key := key_of(finish, rows, centre)
	if _drafts.has(key) or _standing(key) != null:
		return
	var draft := draft_of(key, false)
	draft.stock.parts = _shelf.parts.duplicate()
	FrameBudget.begin(&"z.start")
	draft.start_from_stock()
	FrameBudget.end(&"z.start")
	_drafts[key] = draft


func stand(holder: Node3D, finish: Dictionary, rows: Array, centre: Vector3, label: String) -> void:
	FrameBudget.begin(&"z.stand")
	x_stand(holder, finish, rows, centre, label)
	FrameBudget.end(&"z.stand")

func x_stand(holder: Node3D, finish: Dictionary, rows: Array, centre: Vector3, label: String) -> void:
	var key := key_of(finish, rows, centre)
	var pour := _pour_for(key)
	for node: MeshInstance3D in pour.nodes():
		node.name = label
		node.set_meta(POUR, pour)
		holder.add_child(node, true)
	pour.drop_sources()
	if pour.waits.is_empty():
		_drawn[key] = weakref(pour)


func in_work() -> int:
	return _drafts.values().filter(func(draft: HouseDraft) -> bool: return not Workers.is_done(draft.task)).size()


func stats() -> Dictionary:
	return {"frames_drafted": drafted, "frames_kept": kept, "frames_made_here": made_here, "frames_late": late, "frames_in_work": in_work()}


func tidy() -> void:
	for draft: HouseDraft in _drafts.values():
		Workers.let_go(draft.task)
	_drafts.clear()
	for key: Array in _drawn.keys():
		if _standing(key) == null:
			_drawn.erase(key)


func shelving() -> bool:
	return not _to_shelve.is_empty()


func shelve_some(until: int) -> void:
	var turns := _to_shelve.size()
	while turns > 0 and Time.get_ticks_usec() < until:
		turns -= 1
		var file: String = _to_shelve.pop_front()
		if not HouseKitParts.file_there(file):
			_to_shelve.append(file)
			continue
		_shelf.fetch(file)
		if not _shelf.waits.is_empty():
			_shelf.parts.erase(file)
			_shelf.waits.clear()


func _standing(key: Array) -> HouseKitCrown.Pour:
	return _drawn[key].get_ref() if _drawn.has(key) else null


func _pour_for(key: Array) -> HouseKitCrown.Pour:
	var standing := _standing(key)
	if standing != null:
		kept += 1
		return standing
	var draft: HouseDraft = _drafts.get(key)
	_drafts.erase(key)
	if draft != null and draft.done_from_stock():
		drafted += 1
		return draft.pour
	if draft != null:
		late += 1
		Workers.let_go(draft.task)
	made_here += 1
	print("HERE ", key[0], " ", key[1], " ", (key[2] as Array).size(), " ", TypedRead.dict_of((key[2] as Array)[0]).get("key", ""))
	draft = draft_of(key, true)
	draft.lay()
	return draft.pour
