class_name ReadyDressing
extends RefCounted

var own: DressingPlan = null
var features: DressingPlan = null
var marks: Dictionary = {}
var on_dial: bool = false
var looks: Dictionary = {}

static func of(record: Dictionary, groups: Array, kinds: Array, kit: String, dial: Dictionary, dialled: bool) -> ReadyDressing:
	if record.is_empty():
		return null
	var made: Dictionary = DressingStore.read(record, groups, kinds, kit)
	if made.is_empty():
		return null
	var ready := ReadyDressing.new()
	ready.on_dial = dialled
	ready.marks = made["marks"]
	ready.own = made[DressingStore.OWN]
	ready.own.lay_out(dial, dialled)
	ready.own.keep_laid()
	ready.features = made.get(DressingStore.FEATURES)
	if ready.features != null:
		ready.features.lay_out(dial, false)
		ready.features.keep_laid()
	return ready

func instances() -> int:
	var sum: int = 0
	for plan: DressingPlan in [own, features]:
		if plan != null:
			for rows: DressingRows in plan.rows:
				sum += rows.count
	return sum
