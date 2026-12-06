extends SceneTree

const Census = preload("res://tools/warm_kinds_census.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const MaterialKinds = preload("res://tools/material_kinds.gd")
const RATCHET: String = "res://tests/unheld_kinds_ratchet.json"


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var checking: bool = arguments.has("--check")
	var walk_file: String = HeadlessWorld.argument("walk")
	var walked: Array[Dictionary] = Census.shipped_of(ShaderWarmup.WALKED)
	if not walk_file.is_empty():
		walked = ShaderWarmup.read_file(walk_file)
		if walked.is_empty():
			printerr("warm_kinds: the walk's record %s has no kinds" % walk_file)
			quit(1)
			return
	var rooms: Array[Dictionary] = Census.shipped_of(ShaderWarmup.ROOM)
	var built_rooms: bool = arguments.has("--rooms")
	if built_rooms:
		var map_path: String = HeadlessWorld.argument("map")
		if map_path.is_empty():
			printerr("warm_kinds: --rooms needs --map=")
			quit(2)
			return
		var app: MapExplorer = await HeadlessWorld.boot(self, map_path) as MapExplorer
		await HeadlessWorld.settle_quiet(self, app, 1200)
		rooms = await Census.room_kinds(app.window)
	var census := Census.new()
	var text: String = census.held_set(root, rooms, walked)
	for line: String in census.dropped:
		print("warm_kinds: cannot be made, left out: ", line)
	var failed: bool = not shader_files_held(census)
	for id: String in census.walk_only():
		print("warm_kinds: only the walk draws ", id)
	print("warm_kinds: %d kinds only the walk draws" % census.walk_only().size())
	if checking:
		var stale: bool = not rooms_held(rooms) if built_rooms else FileAccess.get_file_as_string(ShaderWarmup.SHIPPED) != text
		print("warm_kinds: ", "stale, run tools/warm_kinds.sh --rooms" if stale else "current", " (%d kinds)" % census.found.size())
		var kinds_stale: bool = not MaterialKinds.differences().is_empty()
		if kinds_stale:
			print("warm_kinds: the saved material kinds are stale, run tools/material_kinds.sh")
		quit(1 if stale or failed or kinds_stale else 0)
		return
	var out := FileAccess.open(ShaderWarmup.SHIPPED, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	print("warm_kinds: %d kinds written (%s)" % [census.found.size(), census.counts()])
	if not MaterialKinds.differences().is_empty():
		print("warm_kinds: now run tools/material_kinds.sh (the held standard materials are saved kinds)")
	quit(1 if failed else 0)


func rooms_held(rooms: Array[Dictionary]) -> bool:
	var held: Dictionary[String, String] = {}
	for kind: Dictionary in ShaderWarmup.read_file(ShaderWarmup.SHIPPED):
		held[ShaderWarmup.kind_id(kind)] = str(kind["s"])
	var drawn: Dictionary[String, bool] = {}
	var missing: int = 0
	for kind: Dictionary in rooms:
		var id: String = ShaderWarmup.kind_id(kind)
		drawn[id] = true
		if not held.has(id) and ShaderWarmup.unmakeable(kind).is_empty():
			printerr("warm_kinds: a room draws %s, which the held set lacks" % id)
			missing += 1
	for id: String in held:
		if held[id] == ShaderWarmup.ROOM and not drawn.has(id):
			print("warm_kinds: held from the rooms but no room draws it now (gone at the next tools/warm_kinds.sh --rooms): ", id)
	return missing == 0


func shader_files_held(census: Census) -> bool:
	var unheld: PackedStringArray = census.shader_files_unheld()
	var most: int = int((JsonFile.read(RATCHET) as Dictionary).get("shader_files_on_no_format", 0))
	for path: String in unheld:
		print("warm_kinds: a spatial shader file held on no format: ", path)
	print("warm_kinds: %d spatial shader files held on no format (ceiling %d, %s)" % [unheld.size(), most, RATCHET])
	if unheld.size() > most:
		printerr("warm_kinds: more spatial shader files held on no format than the ceiling allows")
		return false
	return true
