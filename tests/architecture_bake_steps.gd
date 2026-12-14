extends RefCounted

# Split from architecture_smoke.gd (file size): the bake-steps-on-tests check.

## The scripts the bake's recipes run (BAKE_RECIPES: `tools/NAME.gd` and `bake/steps/NAME.gd` named in them) and the tools/ and bake/ scripts they preload, through
## every preload: each of them that preloads a script under res://tests/, as "<script>: <the test script>". A bake step loads the
## map through BakeLoad (tools/found_gd/steps/bake_load.gd), never through test code.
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
