# tier: map
extends "res://tests/test_support.gd"

const Census = preload("res://tools/warm_kinds_census.gd")
const RATCHET: String = "res://tests/unheld_kinds_ratchet.json"

var failed: bool = false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var census := Census.new()
	var text: String = census.held_set(root, Census.shipped_of(ShaderWarmup.ROOM), Census.shipped_of(ShaderWarmup.WALKED))
	check(FileAccess.get_file_as_string(ShaderWarmup.SHIPPED) == text,
		"data/render/warm_kinds.json is what tools/warm_kinds.sh writes from the figures, the catalogues, the rooms as last built, the walk and the twins (%s)" % census.counts())
	var unheld: PackedStringArray = census.shader_files_unheld()
	var most: int = int((JsonFile.read(RATCHET) as Dictionary).get("shader_files_on_no_format", 0))
	check(unheld.size() <= most, "every spatial shader file is held on a format, at most %d not yet (%s): %s" % [most, RATCHET,
		", ".join(unheld)])
	print("warm_kinds_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)
