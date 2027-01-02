class_name HousesAhead
extends RefCounted

const STEP_USEC: int = 1000

var drafts: Dictionary[String, HouseDraft] = {}
var _since_msec: int = Time.get_ticks_msec()

func _init(designs: Dictionary[String, String]) -> void:
	for edge: String in designs:
		drafts[edge] = HouseKitCrown.ring_draft(designs[edge], edge)

func step(until: int) -> void:
	for draft: HouseDraft in drafts.values():
		if not draft.ready() and (Time.get_ticks_usec() >= until or not draft.step(until)):
			return

func waits() -> bool:
	return drafts.values().any(func(draft: HouseDraft) -> bool: return not draft.ready())

func out_msec() -> int:
	return Time.get_ticks_msec() - _since_msec

func take() -> Dictionary[String, HouseDraft]:
	var made: Dictionary[String, HouseDraft] = {}
	for edge: String in drafts.keys():
		if drafts[edge].ready():
			made[edge] = drafts[edge]
			drafts.erase(edge)
	let_go()
	return made

func let_go() -> void:
	for draft: HouseDraft in drafts.values():
		draft.let_go()
	drafts.clear()
