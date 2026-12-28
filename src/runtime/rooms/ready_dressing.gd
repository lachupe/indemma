class_name ReadyDressing
extends RefCounted

var own: DressingPlan = null
var features: DressingPlan = null
var marks: Dictionary = {}
var on_dial: bool = false
var looks: Dictionary[String, Array] = {}
var _appearance: Variant = null
var _sequence := PackedByteArray()

static func of(record: Dictionary, groups: Array, kinds: Array, kit: String, dial: Dictionary, dialled: bool, features_on: bool = true) -> ReadyDressing:
	if record.is_empty():
		return null
	if not features_on:
		# Do not unpack, lay out or prepare the optional plan. The original record stays intact for live changes.
		var models: Dictionary = record.get("models", {})
		record = {"models": {DressingStore.OWN: models[DressingStore.OWN]} if models.has(DressingStore.OWN) else {}, "marks": record.get("marks", {})}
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

func prepare_rows(kit: String, appearance: Array) -> int:
	var sum: int = 0
	var kinds := PackedStringArray()
	for plan: DressingPlan in [own, features]:
		if plan != null:
			for rows: DressingRows in plan.rows:
				sum += rows.count
				if not appearance.is_empty():
					kinds.append(rows.kind)
	if not appearance.is_empty():
		_appearance = appearance
		_sequence = var_to_bytes([kit, appearance, own.rows.size(), features != null, kinds])
	return sum

func take_sequence(appearance: Array, wood: String) -> PackedByteArray:
	var key := PackedByteArray()
	if wood.is_empty() and is_same(appearance, _appearance):
		key = _sequence
	_appearance = null
	_sequence = PackedByteArray()
	return key
