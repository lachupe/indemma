extends SceneTree

const Census = preload("res://tools/warm_kinds_census.gd")


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var walk_file: String = ""
	for argument: String in arguments:
		if argument.begins_with("--walk="):
			walk_file = argument.trim_prefix("--walk=")
	var walked: Array[Dictionary] = Census.shipped_walk()
	if not walk_file.is_empty():
		walked = ShaderWarmup.read_file(walk_file)
		if walked.is_empty():
			printerr("warm_kinds: the walk's record %s has no kinds" % walk_file)
			quit(1)
			return
	var census := Census.new()
	var text: String = census.held_set(root, walked)
	for line: String in census.dropped:
		print("warm_kinds: cannot be made, left out: ", line)
	if arguments.has("--check"):
		var stale: bool = FileAccess.get_file_as_string(ShaderWarmup.SHIPPED) != text
		print("warm_kinds: ", "stale, run tools/warm_kinds.sh" if stale else "current", " (%d kinds)" % census.found.size())
		quit(1 if stale else 0)
		return
	var out := FileAccess.open(ShaderWarmup.SHIPPED, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	print("warm_kinds: %d kinds written (%s)" % [census.found.size(), census.counts()])
	quit(0)
