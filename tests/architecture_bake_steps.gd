extends RefCounted

const BAKE_RECIPES: Array[String] = ["res://bake/release.sh", "res://bake/baseline.sh", "res://tools/found_refresh.sh",
	"res://tools/height_quick_world.sh"]
static func on_tests() -> PackedStringArray:
	var named := RegEx.create_from_string("(?:tools|bake)/[A-Za-z0-9_/]+\\.gd")
	var preloads := RegEx.create_from_string("preload\\(\"(res://[^\"]+\\.gd)\"\\)")
	var queue: Array[String] = []
	for recipe: String in BAKE_RECIPES:
		for found: RegExMatch in named.search_all(FileAccess.get_file_as_string(recipe)):
			queue.append("res://" + found.get_string())
	var seen: Dictionary = {}
	var result: PackedStringArray = []
	while not queue.is_empty():
		var script: String = queue.pop_back()
		if seen.has(script) or not FileAccess.file_exists(script):
			continue
		seen[script] = true
		for found: RegExMatch in preloads.search_all(FileAccess.get_file_as_string(script)):
			var target: String = found.get_string(1)
			if target.begins_with("res://tests/"):
				result.append("%s: %s" % [script.trim_prefix("res://"), target])
			elif target.begins_with("res://tools/") or target.begins_with("res://bake/"):
				queue.append(target)
	if seen.is_empty():
		result.append("no tools/*.gd or bake/*.gd found in %s" % ", ".join(BAKE_RECIPES))
	return result
