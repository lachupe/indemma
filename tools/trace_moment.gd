extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var path: String = HeadlessWorld.argument("record", "")
	var wanted: String = HeadlessWorld.argument("find", "")
	if not FileAccess.file_exists(path) or wanted.is_empty():
		push_error("trace_moment: --record=FOLDER/wire.jsonl --find=WORDS (or --find=#N, --find=\"byte N\")")
		quit(2)
		return
	var entries: Array[Dictionary] = []
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var entry: Variant = JSON.parse_string(line)
		if entry is Dictionary:
			entries.append(entry)
	var told: Dictionary = LineTrace.of(entries, wanted)
	var way: Array = told.get("way", [told.get("error", "")])
	print("\n".join(PackedStringArray(way)))
	quit(1 if told.has("error") else 0)
