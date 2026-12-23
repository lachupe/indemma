# tier: fast
extends "res://tests/lids_ahead_smoke.gd"

func run() -> void:
	var roofs := load("res://src/runtime/world/window_roofs.gd") as GDScript
	var fixed: String = roofs.source_code
	var call_body: String = "func fit_arrived_lids() -> void:\n"
	check(fixed.contains(call_body), "the refit on arrival is there to be taken out")
	roofs.source_code = fixed.replace(call_body, call_body + "\tpass\n\nfunc fit_taken_out() -> void:\n")
	check(roofs.reload(true) == OK, "the refit on arrival is taken out")
	measured_on_arrival()
	roofs.source_code = fixed
	check(roofs.reload(true) == OK, "the refit on arrival is put back")
	end_test(0)
