# tier: fast
extends "res://tests/test_support.gd"

# A release's packs (FEAT.418, ADRs 0177 and 0179): PackLoader takes, pack by pack, an update's copy when the code reads
# its format and its file has the named size, and the install's otherwise, in the order code, playdata, world, then the
# rest; the engine pack is never loaded. No install manifest (a repo checkout) means nothing happens. End to end, a pack
# written with PCKPacker into a made-up install is loaded and its file read through res://, and an update's newer
# copy of it replaces it. No map.
#
#   ./run.sh --headless --script tests/pack_loader_smoke.gd

var failed: bool = false


func run() -> void:
	reads_the_manifest()
	plans()
	loads_end_to_end()
	print("pack_loader_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func manifest(packs: Array[Dictionary], release: String = "2026.12.01-1") -> ReleaseManifest:
	return ReleaseManifest.parse(JSON.stringify({"schema": 1, "release": release, "platform": "linux.x86_64",
		"packs": packs}))


func install_manifest() -> ReleaseManifest:
	return manifest([
		{"name": "engine-linux.x86_64", "version": "engine-1", "godot": "4.7.2"},
		{"name": "launcher", "version": "launcher-1", "file": "launcher.pck", "format": 1, "bytes": 5},
		{"name": "props", "version": "props-1", "file": "packs/props.pck", "format": 1, "bytes": 30},
		{"name": "code", "version": "code-1", "file": "indemma.pck", "format": 1, "godot": PackLoader._engine_version(),
			"accepts": {"playdata": [1, 2], "world": [1]}},
		{"name": "world", "version": "world-1", "file": "packs/world.pck", "format": 1, "bytes": 20},
		{"name": "playdata", "version": "playdata-1", "file": "packs/playdata.pck", "format": 1, "bytes": 10},
	])


func reads_the_manifest() -> void:
	var read: ReleaseManifest = install_manifest()
	check(read.problems.is_empty(), "a good manifest has no problems: %s" % ", ".join(read.problems))
	check_eq(read.entries.size(), 6, "every pack is read")
	var code: ReleaseManifest.Entry = read.entry("code")
	check(code != null and code.accepts_format("playdata", 2) and not code.accepts_format("world", 2),
		"the code pack's accepted formats are read")
	check(not ReleaseManifest.parse("[1]").problems.is_empty(), "a list is no manifest")
	check(not ReleaseManifest.parse(JSON.stringify({"schema": 9, "packs": []})).problems.is_empty(),
		"another schema is refused")
	check(ReleaseManifest.read(test_path("no-install")) == null, "no manifest under a folder reads as none")


func plans() -> void:
	var sizes: Dictionary[String, int] = {"u/packs/playdata.pck": 11, "u/packs/world.pck": 21, "u/packs/props.pck": 99}
	var size_of: Callable = func(path: String) -> int: return sizes.get(path, -1)
	var none: PackLoader.Plan = PackLoader.plan(install_manifest(), null, "i", "u", size_of)
	check_eq(names(none), ["playdata", "world", "props"], "install only: playdata, world, then the rest; no engine, no launcher, no code")
	check(none.choices.all(func(c: PackLoader.Choice) -> bool: return not c.from_update and c.path.begins_with("i/")),
		"install only: every pack from the install")
	var update: ReleaseManifest = manifest([
		{"name": "playdata", "version": "playdata-2", "file": "packs/playdata.pck", "format": 2, "bytes": 11},
		{"name": "world", "version": "world-2", "file": "packs/world.pck", "format": 2, "bytes": 21},
		{"name": "props", "version": "props-2", "file": "packs/props.pck", "format": 1, "bytes": 31},
	])
	var made: PackLoader.Plan = PackLoader.plan(install_manifest(), update, "i", "u", size_of)
	var by_name: Dictionary[String, PackLoader.Choice] = {}
	for choice: PackLoader.Choice in made.choices:
		by_name[choice.name] = choice
	check(by_name["playdata"].from_update and by_name["playdata"].path == "u/packs/playdata.pck",
		"an update's playdata in an accepted format and the right size wins")
	check(not by_name["world"].from_update, "an update's world in a format the code does not read is refused")
	check(not by_name["props"].from_update, "an update's pack with the wrong size is refused")
	check_eq(made.refused.size(), 2, "both refusals are said")
	var line: String = PackLoader.describe(made)
	check("playdata playdata-2 (update)" in line and "1 from updates" in line and "refused" in line,
		"the start line names the update and the refusals: " + line)
	check(line.contains("code code-"), "and the code's version: " + line)
	var old_code: ReleaseManifest = manifest([
		{"name": "code", "version": "code-2", "file": "packs/code.pck", "format": 1, "godot": "4.1", "bytes": 5}])
	var refused_code: PackLoader.Plan = PackLoader.plan(install_manifest(), old_code, "i", "u", size_of)
	check(refused_code.choices.all(func(c: PackLoader.Choice) -> bool: return c.name != "code"),
		"an update's code for another Godot version is not loaded")


func names(made: PackLoader.Plan) -> Array:
	return made.choices.map(func(c: PackLoader.Choice) -> String: return c.name)


func loads_end_to_end() -> void:
	var install: String = test_path("release-install")
	var update: String = test_path("release-update")
	write_pack(install, "one from the install")
	write_manifest(install, install.path_join("packs/playdata.pck"), "playdata-1")
	var loader := PackLoader.new()
	loader.start(install, update)
	check(loader.failed.is_empty(), "the install's pack loads")
	check_eq(str(ProjectSettings.get_setting(PackLoader.VERSION_SETTING)), "r",
		"the release's name comes from the installed manifest (override.cfg does not name it)")
	check_eq(FileAccess.get_file_as_string("res://release_smoke/said.txt"), "one from the install",
		"its file is read through res://")
	write_pack(update, "one from an update")
	write_manifest(update, update.path_join("packs/playdata.pck"), "playdata-2")
	loader.start(install, update)
	check_eq(FileAccess.get_file_as_string("res://release_smoke/said.txt"), "one from an update",
		"an update's newer copy replaces it")
	check("1 from updates" in loader.summary, "and the start line says so: " + loader.summary)
	loader.free()


func write_pack(root: String, said: String) -> void:
	DirAccess.make_dir_recursive_absolute(root.path_join("packs"))
	var source: String = root.path_join("said.txt")
	var file: FileAccess = FileAccess.open(source, FileAccess.WRITE)
	file.store_string(said)
	file.close()
	var packer := PCKPacker.new()
	packer.pck_start(root.path_join("packs/playdata.pck"))
	packer.add_file("res://release_smoke/said.txt", source)
	packer.flush()


func write_manifest(root: String, pack: String, version: String) -> void:
	var text: String = JSON.stringify({"schema": 1, "release": "r", "packs": [
		{"name": "code", "version": "code-1", "file": "indemma.pck", "format": 1, "accepts": {"playdata": [1]}},
		{"name": "playdata", "version": version, "file": "packs/playdata.pck", "format": 1,
			"bytes": PackLoader.file_size(pack)}]})
	var file: FileAccess = FileAccess.open(root.path_join(ReleaseManifest.PATH), FileAccess.WRITE)
	file.store_string(text)
	file.close()
