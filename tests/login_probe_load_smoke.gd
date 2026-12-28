# tier: fast
extends "res://tests/test_support.gd"

func _initialize() -> void:
	var probe: GDScript = load("res://tests/login_label_probe_2194.gd")
	var loads: bool = probe != null and probe.can_instantiate()
	check(loads, "the label probe loads")
	end_test(0 if loads else 1)
