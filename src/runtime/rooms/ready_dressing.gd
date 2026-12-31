class_name ReadyDressing
extends RefCounted
const LapSpy_ready_dressing = preload("res://tools/lap_spy.gd")

var own: DressingPlan = null
var features: DressingPlan = null
var marks: Dictionary = {}
var on_dial: bool = false
var looks: Dictionary[String, Array] = {}
var _appearance: Variant = null
var _sequence := PackedByteArray()

static func of(record: Dictionary, groups: Array, kinds: Array, kit: String, dial: Dictionary, dialled: bool, features_on: bool = true) -> ReadyDressing:
	LapSpy_ready_dressing.lap("ready_dressing:13")
	if record.is_empty():
		LapSpy_ready_dressing.lap("ready_dressing:14")
		return null
	LapSpy_ready_dressing.lap("ready_dressing:15")
	if not features_on:
		LapSpy_ready_dressing.lap("ready_dressing:16")
		var models: Dictionary = record.get("models", {})
		LapSpy_ready_dressing.lap("ready_dressing:17")
		record = {"models": {DressingStore.OWN: models[DressingStore.OWN]} if models.has(DressingStore.OWN) else {}, "marks": record.get("marks", {})}
	LapSpy_ready_dressing.lap("ready_dressing:18")
	var made: Dictionary = DressingStore.read(record, groups, kinds, kit)
	LapSpy_ready_dressing.lap("ready_dressing:19")
	if made.is_empty():
		LapSpy_ready_dressing.lap("ready_dressing:20")
		return null
	LapSpy_ready_dressing.lap("ready_dressing:21")
	var ready := ReadyDressing.new()
	LapSpy_ready_dressing.lap("ready_dressing:22")
	ready.on_dial = dialled
	LapSpy_ready_dressing.lap("ready_dressing:23")
	ready.marks = made["marks"]
	LapSpy_ready_dressing.lap("ready_dressing:24")
	ready.own = made[DressingStore.OWN]
	LapSpy_ready_dressing.lap("ready_dressing:25")
	ready.own.lay_out(dial, dialled)
	LapSpy_ready_dressing.lap("ready_dressing:26")
	ready.own.keep_laid()
	LapSpy_ready_dressing.lap("ready_dressing:27")
	ready.features = made.get(DressingStore.FEATURES)
	LapSpy_ready_dressing.lap("ready_dressing:28")
	if ready.features != null:
		LapSpy_ready_dressing.lap("ready_dressing:29")
		ready.features.lay_out(dial, false)
		LapSpy_ready_dressing.lap("ready_dressing:30")
		ready.features.keep_laid()
	LapSpy_ready_dressing.lap("ready_dressing:31")
	return ready

func prepare_rows(kit: String, appearance: Array) -> int:
	LapSpy_ready_dressing.lap("ready_dressing:34")
	var sum: int = 0
	LapSpy_ready_dressing.lap("ready_dressing:35")
	var kinds := PackedStringArray()
	LapSpy_ready_dressing.lap("ready_dressing:36")
	for plan: DressingPlan in [own, features]:
		LapSpy_ready_dressing.lap("ready_dressing:37")
		if plan != null:
			LapSpy_ready_dressing.lap("ready_dressing:38")
			for rows: DressingRows in plan.rows:
				LapSpy_ready_dressing.lap("ready_dressing:39")
				sum += rows.count
				LapSpy_ready_dressing.lap("ready_dressing:40")
				if not appearance.is_empty():
					LapSpy_ready_dressing.lap("ready_dressing:41")
					kinds.append(rows.kind)
	LapSpy_ready_dressing.lap("ready_dressing:42")
	if not appearance.is_empty():
		LapSpy_ready_dressing.lap("ready_dressing:43")
		_appearance = appearance
		LapSpy_ready_dressing.lap("ready_dressing:44")
		_sequence = var_to_bytes([kit, appearance, own.rows.size(), features != null, kinds])
	LapSpy_ready_dressing.lap("ready_dressing:45")
	return sum

func take_sequence(appearance: Array, wood: String) -> PackedByteArray:
	LapSpy_ready_dressing.lap("ready_dressing:48")
	var key := PackedByteArray()
	LapSpy_ready_dressing.lap("ready_dressing:49")
	if wood.is_empty() and is_same(appearance, _appearance):
		LapSpy_ready_dressing.lap("ready_dressing:50")
		key = _sequence
	LapSpy_ready_dressing.lap("ready_dressing:51")
	_appearance = null
	LapSpy_ready_dressing.lap("ready_dressing:52")
	_sequence = PackedByteArray()
	LapSpy_ready_dressing.lap("ready_dressing:53")
	return key
