class_name HudInputs
extends Node

signal changed

var owner_name: StringName
var repaints: int = 0
var _dirty: bool = true
var _facts: Array[Callable] = []
var _seen: Array = []
var _follows: Array[Dictionary] = []
var _steps: Array[Callable] = []

func _init(budget_name: StringName = &"hud.inputs") -> void:
	owner_name = budget_name
	name = "Inputs"

static func on(piece: Node, budget_name: StringName, repaint: Callable) -> HudInputs:
	var inputs := HudInputs.new(budget_name)
	piece.add_child(inputs, false, Node.INTERNAL_MODE_FRONT)
	inputs.changed.connect(repaint)
	return inputs

func touch() -> void:
	_dirty = true

func fact(probe: Callable) -> void:
	_facts.append(probe)
	_seen.append(null)
	_dirty = true

func follow(source: Callable, signal_names: PackedStringArray) -> void:
	_follows.append({"source": source, "signals": signal_names, "object": null, "id": 0, "calls": {}})
	_dirty = true

func follow_fight(targets_of: Callable) -> void:
	follow(targets_of, ["picked"])
	follow(func() -> Object: return field_of(targets_of, &"chars"),
		["occupant_added", "occupant_updated", "occupant_removed", "occupants_reset"])
	follow(func() -> Object: return field_of(targets_of, &"vitals"), ["vitals_changed", "status_changed"])
	follow(func() -> Object: return field_of(targets_of, &"group"),
		["member_joined", "member_updated", "member_left", "group_reset", "departure_changed"])
	follow(func() -> Object: return field_of(targets_of, &"friends"), ["changed", "marked"])
	fact(func() -> Variant:
		var targets: Variant = targets_of.call()
		return [(targets as Object).get(&"selected"), (targets as Object).get(&"lost")] if is_instance_valid(targets) else null)

static func field_of(source: Callable, field: StringName) -> Object:
	var holder: Variant = source.call()
	if not is_instance_valid(holder):
		return null
	var value: Variant = (holder as Object).get(field)
	return value if is_instance_valid(value) else null

func animate(step: Callable) -> void:
	if not _steps.has(step):
		_steps.append(step)

func animating(step: Callable) -> bool:
	return _steps.has(step)

func _process(delta: float) -> void:
	FrameBudget.begin(owner_name)
	look(delta)
	FrameBudget.end(owner_name)

func look(delta: float) -> void:
	for step: Callable in _steps.duplicate():
		if not step.is_valid() or not bool(step.call(delta)):
			_steps.erase(step)
	for followed: Dictionary in _follows:
		var found: Variant = (followed["source"] as Callable).call()
		var now: Object = found if is_instance_valid(found) else null
		var id: int = now.get_instance_id() if now != null else 0
		if id == int(followed["id"]):
			continue
		var was: Variant = followed["object"]
		if is_instance_valid(was):
			var old: Object = was
			for signal_name: String in followed["calls"]:
				if old.is_connected(signal_name, followed["calls"][signal_name]):
					old.disconnect(signal_name, followed["calls"][signal_name])
		followed["calls"] = {}
		followed["object"] = now
		followed["id"] = id
		if now != null:
			for signal_name: String in followed["signals"]:
				if now.has_signal(signal_name):
					var count: int = arity(now, signal_name)
					var call: Callable = touch.unbind(count) if count > 0 else touch
					now.connect(signal_name, call)
					followed["calls"][signal_name] = call
		_dirty = true
	for index: int in range(_facts.size()):
		var now: Variant = _facts[index].call()
		var was: Variant = _seen[index]
		if typeof(now) != typeof(was) or now != was:
			_seen[index] = now
			_dirty = true
	if _dirty:
		_dirty = false
		repaints += 1
		changed.emit()

static func arity(object: Object, signal_name: String) -> int:
	for found: Dictionary in object.get_signal_list():
		if str(found["name"]) == signal_name:
			return (found["args"] as Array).size()
	return 0
