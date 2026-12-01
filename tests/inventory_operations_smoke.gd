# tier: fast
extends "res://tests/test_support.gd"
const Operations = preload("res://src/runtime/hud/inventory_operations.gd")
var failures: int = 0
func check(value: bool, message: String) -> void:
	checks_run += 1
	if not value:
		failures += 1
		push_error(message)
func _initialize() -> void:
	var op := Operations.new()
	var sent: Array[String] = []
	var outcomes: Array[String] = []
	op.command_requested.connect(func(command: String) -> void: sent.append(command))
	op.completed.connect(func(status: String, _message: String) -> void: outcomes.append(status))
	var steps: Array = [func() -> Dictionary: return {"command": "get helmet equipment.backpack"}, func() -> Dictionary: return {"command": "inventory"}]
	check(op.start(steps, 0), "starts operation")
	check(not op.start(steps, 0), "rejects overlapping UI operation")
	op.observe({"id": "first", "command": sent[0], "status": "pending"}, 10)
	op.observe({"id": "unrelated", "status": "observed"}, 20)
	check(sent.size() == 1, "unrelated response cannot advance")
	op.observe({"id": "first", "status": "observed"}, 30)
	check(sent.size() == 2 and sent.back() == "inventory", "confirmed result advances")
	op.observe({"id": "query", "command": "inventory", "status": "pending"}, 40)
	op.observe({"id": "query", "status": "observed"}, 50)
	check(not op.active and outcomes.back() == "observed", "query completes operation")
	for status: String in ["refused", "partial", "unknown", "ambiguous"]:
		sent.clear()
		op.start(steps, 100)
		op.observe({"id": status, "command": sent[0], "status": "pending"}, 101)
		op.observe({"id": status, "status": status}, 102)
		check(sent.size() == 1 and not op.active, status + " stops unsent steps")
	sent.clear()
	op.start(steps, 1000)
	op.tick(18000)
	check(sent.size() == 1 and not op.active, "timeout never retries")
	op.start(steps, 20000)
	op.observe({"id": "manual", "command": "drop sword", "status": "pending"}, 20001)
	check(not op.active and outcomes.back() == "ambiguous", "manual command overlap stops chain")
	op.start([func() -> Dictionary: return {"command": "get helmet", "verify": func(_reply: Dictionary) -> bool: return false}], 30000)
	op.observe({"id": "wrong", "command": "get helmet", "status": "pending"}, 30001)
	op.observe({"id": "wrong", "status": "observed"}, 30002)
	check(outcomes.back() == "unknown", "wrong item evidence is not accepted")
	print("Inventory operations smoke: %d failures" % failures)
	end_test(1 if failures else 0)
