# tier: map
extends "res://tests/test_support.gd"

const Census = preload("res://tools/warm_kinds_census.gd")

var failed: bool = false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var census := Census.new()
	var text: String = census.held_set(root, Census.shipped_walk())
	check(FileAccess.get_file_as_string(ShaderWarmup.SHIPPED) == text,
		"data/render/warm_kinds.json is what tools/warm_kinds.sh writes from the catalogues, the walk and the twins (%s)" % census.counts())
	print("warm_kinds_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)
