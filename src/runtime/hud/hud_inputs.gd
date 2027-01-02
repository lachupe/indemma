class_name HudInputs
extends Node

const ALONE: StringName = &"hud.inputs"

var owner_name: StringName
var repaint: Callable
var repaints: int = 0
var stale: bool = true
var driver: Hud
var _facts: Array[Callable] = []
var _seen: Array = []
var _steps: Array[Callable] = []

func _init(budget_name: StringName = ALONE, work: Callable = Callable()) -> void:
	owner_name = budget_name
	repaint = work
	name = "Inputs"

static func on(piece: Node, budget_name: StringName, work: Callable) -> HudInputs:
	var inputs := HudInputs.new(budget_name, work)
	piece.add_child(inputs, false, Node.INTERNAL_MODE_FRONT)
	return inputs

func touch(_first: Variant = null, _second: Variant = null, _third: Variant = null) -> void:
	stale = true

func hear(heard: Signal) -> void:
	if not heard.is_connected(touch):
		heard.connect(touch)
		stale = true

func forget(heard: Signal) -> void:
	if heard.is_connected(touch):
		heard.disconnect(touch)

func fact(probe: Callable) -> void:
	_facts.append(probe)
	_seen.append(null)
	stale = true

func animate(step: Callable) -> void:
	if not _steps.has(step):
		_steps.append(step)

func animating(step: Callable) -> bool:
	return _steps.has(step)

func _enter_tree() -> void:
	var above: Node = get_parent()
	while above != null and not above is Hud:
		above = above.get_parent()
	driver = above as Hud
	if driver != null:
		driver.pieces.append(self)
	set_process(driver == null)

func _ready() -> void:
	set_process(driver == null)

func _exit_tree() -> void:
	if driver != null:
		driver.pieces.erase(self)
	driver = null

func _process(delta: float) -> void:
	FrameBudget.begin(ALONE)
	look(delta)
	FrameBudget.end(ALONE)

func look(delta: float) -> void:
	for index: int in range(_facts.size()):
		var now: Variant = _facts[index].call()
		var was: Variant = _seen[index]
		if typeof(now) != typeof(was) or now != was:
			_seen[index] = now
			stale = true
	if not stale and _steps.is_empty():
		return
	FrameBudget.begin(owner_name)
	var at: int = 0
	while at < _steps.size():
		var step: Callable = _steps[at]
		if step.is_valid() and bool(step.call(delta)):
			at += 1
		else:
			_steps.erase(step)
	if stale:
		stale = false
		repaints += 1
		if repaint.is_valid():
			repaint.call()
	FrameBudget.end(owner_name)
