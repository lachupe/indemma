# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var names: Array[String] = ["kit:cavekit/wall.glb", "kit:none/such.glb", ""]
	for own: Variant in WallKits.windows():
		for ending: String in ["", ":m", ":lining"]:
			names.append("kit:" + WallKits.kit_file(str(own)) + ending)
	for kit: String in WallKits.kits():
		for own: Variant in TypedRead.dict(WallKits.row(kit), "files").values():
			names.append("kit:" + WallKits.kit_file(str(own)))
	var pieces := SidePieces.new()
	var wrong: Array[String] = []
	for name: String in names:
		var stuff: SidePieces.Stuff = pieces.stuff_of(name)
		if stuff.rough != WallKits.bare_rock(name.trim_prefix("kit:").get_slice(":", 0)) or stuff.window != SidePieces.window_share(name):
			wrong.append(name)
		check(is_same(pieces.stuff_of(name), stuff), "a wall part's stuff is looked up once: %s" % name)
	check(wrong.is_empty(), "a wall part's stuff is what the kit table says of its file: %s" % [wrong])
	check(names.any(func(name: String) -> bool: return pieces.stuff_of(name).rough), "some kit file is bare rock")
	check(names.any(func(name: String) -> bool: return pieces.stuff_of(name).window > 0.0), "some kit file has a window")
	end_test(1 if failed else 0)
