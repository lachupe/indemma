extends SceneTree

const Census = preload("res://tools/warm_kinds_census.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var checking: bool = OS.get_cmdline_user_args().has("--check")
	var walk_file: String = HeadlessWorld.argument("walk")
	var walked: Array[Dictionary] = Census.shipped_of(Census.WALK)
	var walk: int = Census.walks_shipped()
	if not walk_file.is_empty():
		var seen: Array[Dictionary] = ShaderWarmup.read_file(walk_file)
		if seen.is_empty():
			printerr("warm_kinds: the walk's file %s has no kinds" % walk_file)
			quit(1)
			return
		walk += 1
		walked = Census.walked_again(walked, seen, walk)
	var census := Census.new()
	var text: String = census.held_set(root, walked, walk)
	for id: String in census.expired:
		print("warm_kinds: unseen in %d walks, left out: %s" % [Census.UNSEEN_MOST, id])
	for line: String in census.dropped:
		print("warm_kinds: cannot be made, left out: ", line)
	for path: String in census.needs_dropped:
		print("warm_kinds: a need names no shader, left out: ", path)
	var unheld: PackedStringArray = census.shader_files_unheld()
	for path: String in unheld:
		print("warm_kinds: a spatial shader file held on no format: ", path)
	print("warm_kinds: %d spatial shader files held on no format" % unheld.size())
	var unwarmed: PackedStringArray = census.shader_files_unwarmed()
	for path: String in unwarmed:
		print("warm_kinds: a shader file of another mode no owner says how it is warmed (%s {\"shader\": ..., \"warmed\": ...}): %s" % [Census.ASK, path])
	for line: String in census.unread:
		print("warm_kinds: unread: ", line)
	var observed: PackedStringArray = census.material_only()
	for material: String in observed:
		print("warm_kinds: material seen by the walk on no layout, its use not traced: ", material)
	print("warm_kinds: %d material-only walk observations, no layout proven by them" % observed.size())
	var alone: PackedStringArray = census.walk_only()
	for id: String in alone:
		print("warm_kinds: unmapped, seen by a walk alone, no owner declares it: ", id)
	print("warm_kinds: %d unmapped walk kinds" % alone.size())
	if checking:
		var stale: bool = FileAccess.get_file_as_string(ShaderWarmup.SHIPPED) != text
		print("warm_kinds: ", "stale, run tools/warm_kinds.sh" if stale else "current", " (%s)" % census.counts())
		quit(1 if stale or not alone.is_empty() or not census.unread.is_empty() or not unheld.is_empty() or not unwarmed.is_empty() else 0)
		return
	if not census.aged_unowned.is_empty():
		printerr("warm_kinds: not written, age would drop an unmapped layout from the walk history: %s" % ", ".join(census.aged_unowned))
		quit(1)
		return
	var out := FileAccess.open(ShaderWarmup.SHIPPED, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	print("warm_kinds: %d kinds written (%s)" % [census.found.size(), census.counts()])
	quit(0)
