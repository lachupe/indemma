# tier: map
extends "res://tests/test_support.gd"

const Census = preload("res://tools/warm_kinds_census.gd")
const RATCHET: String = "res://tests/unheld_kinds_ratchet.json"

var failed: bool = false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var census := Census.new()
	var text: String = census.held_set(root, Census.shipped_of(Census.WALK))
	if FileAccess.get_file_as_string(ShaderWarmup.SHIPPED) != text:
		print("warm_kinds_smoke: STALE: data/render/warm_kinds.json is behind the figures and catalogues (%s): run tools/warm_kinds.sh and commit it" % census.counts())
	check(census.dropped.is_empty(), "every held kind can be made: %s" % ", ".join(census.dropped))
	check(census.needs_dropped.is_empty(), "every need names a shader: %s" % ", ".join(census.needs_dropped))
	var unheld: PackedStringArray = census.shader_files_unheld()
	var most: int = int((JsonFile.read(RATCHET) as Dictionary).get("shader_files_on_no_format", 0))
	if unheld.size() > most:
		print("warm_kinds_smoke: WARNING: %d spatial shader files held on no format, more than %d (%s): %s" % [unheld.size(), most, RATCHET,
			", ".join(unheld)])
	print("warm_kinds_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)
