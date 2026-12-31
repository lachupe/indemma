# tier: fast
extends "res://tests/test_support.gd"


const PLATFORM: String = "linux.x86_64"
const WINDOW: String = "res://src/runtime/launcher/launcher.tscn"

var failed: bool = false


func run() -> void:
	var folder: String = ProjectSettings.globalize_path(test_path("launcher-wipe"))
	var outside: String = folder.path_join("outside")
	var install: String = folder.path_join("install")
	var user: String = folder.path_join("user")
	settings_only(install, user, outside)
	game_too(install, user, outside)
	keeps_its_own_open_files(install, user, outside)
	refused_while_the_game_runs(install, user)
	await from_the_command_line(install)
	await waits_for_the_last_save(install, user, outside)
	print("launcher_wipe_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func settings_only(install: String, user: String, outside: String) -> void:
	make_install(install)
	make_user(user, outside)
	var wipe := LauncherWipe.new(install, user, false)
	check(not wipe.targets().is_empty(), "the wipe lists what it deletes")
	for path: String in wipe.targets():
		check(path.begins_with(user + "/") or path.begins_with(install + "/"), "%s lies in the install or the user folder" % path)
	check_eq(wipe.wipe(), PackedStringArray(), "everything listed is deleted")
	check_eq(names(user), PackedStringArray(["packs"]), "the user folder holds only the downloaded packs")
	check(FileAccess.file_exists(user.path_join("packs/manifest.json")), "the user folder's packs stay")
	check(not FileAccess.file_exists(install.path_join(LauncherRun.SETTINGS)), "the launcher's settings are gone")
	check(LauncherRun.read_automatic(install), "\"Update automatically\" is on again, as at a first start")
	check(ReleaseManifest.read(install) != null, "the installed manifest stays")
	for file: String in ["indemma.pck", "packs/world.pck", "indemma.x86_64", "launcher.pck", "launcher.cfg"]:
		check(FileAccess.file_exists(install.path_join(file)), "the downloaded %s stays" % file)
	check(FileAccess.file_exists(outside.path_join("linked/keep.txt")), "a folder a link pointed to, outside, stays")
	check(FileAccess.file_exists(outside.path_join("keep.cfg")), "a file a link pointed to, outside, stays")
	check(FileAccess.file_exists(user.get_base_dir().path_join(user.get_file() + "-beside.txt")),
		"a file beside the user folder stays")
	check_eq(LauncherWipe.new(install, user, false).targets(), PackedStringArray(), "a second wipe finds nothing")


func game_too(install: String, user: String, outside: String) -> void:
	make_install(install)
	make_user(user, outside)
	check_eq(LauncherWipe.new(install, user, true).wipe(), PackedStringArray(), "everything listed is deleted")
	check_eq(names(user), PackedStringArray(), "the user folder is empty, its packs too")
	check(ReleaseManifest.read(install) == null, "the installed manifest is gone")
	for file: String in ["indemma.pck", "packs/world.pck", LauncherInstaller.PREVIOUS, ".update/indemma.pck.abc.part"]:
		check(not FileAccess.file_exists(install.path_join(file)) and not DirAccess.dir_exists_absolute(
			install.path_join(file)), "the downloaded %s is gone" % file)
	for file: String in ["indemma.x86_64", "launcher.x86_64", "launcher.pck", "launcher.cfg", ".update/lock"]:
		check(FileAccess.file_exists(install.path_join(file)), "the launcher's %s stays" % file)
	check(FileAccess.file_exists(outside.path_join("linked/keep.txt")), "outside the folders nothing is touched")


func keeps_its_own_open_files(install: String, user: String, outside: String) -> void:
	make_install(install)
	make_user(user, outside)
	var open_log: String = user.path_join("logs/godot.log")
	for with_game: bool in [false, true]:
		var wipe := LauncherWipe.new(install, user, with_game)
		wipe.held = PackedStringArray([open_log])
		var listed: PackedStringArray = wipe.targets()
		check(open_log not in listed, "the wipe never lists the file the launcher holds open (game %s)" % with_game)
		check(user.path_join("logs") not in listed, "nor the folder around it")
		check(listed.has(user.path_join("renderer.cfg")), "other settings are still listed")
		check(wipe.kept().has("the launcher's own open file %s" % open_log), "the wipe says it keeps the open file")
	var own: PackedStringArray = LauncherWipe.own_open_files()
	var game_logs: String = user.path_join("logs/godot.log")
	DirAccess.remove_absolute(open_log)
	write(game_logs, "state")
	check(own.is_empty() or own[0].ends_with("/logs/godot.log"), "the launcher's log comes from the project setting")
	var plain := LauncherWipe.new(install, user, true)
	plain.held = PackedStringArray()
	check(user.path_join("logs") in plain.targets(), "the game's own logs are wiped when nothing is held there")
	var game_dir := LauncherWipe.new(install, user, true)
	game_dir.held = PackedStringArray([user.path_join("elsewhere/launcher.log")])
	check(user.path_join("logs") in game_dir.targets(), "a log held in another folder leaves the game's logs listed")
	check_eq(wipe_failures(install, user, open_log), PackedStringArray(), "the wipe with the log held reports no failure")
	check(FileAccess.file_exists(open_log), "the held file is still there")


func wipe_failures(install: String, user: String, open_log: String) -> PackedStringArray:
	var wipe := LauncherWipe.new(install, user, true)
	wipe.held = PackedStringArray([open_log])
	return wipe.wipe()


func refused_while_the_game_runs(install: String, user: String) -> void:
	make_install(install)
	DirAccess.make_dir_recursive_absolute(user)
	write(user.path_join("settings.cfg"), "[ui]\n")
	write(install.path_join(LauncherInstaller.GAME_MARK), "1\n\n")
	var refused: PackedStringArray = LauncherWipe.new(install, user, true).wipe()
	check(refused.size() == 1 and "running" in refused[0], "a running game refuses the wipe (%s)" % "; ".join(refused))
	check(FileAccess.file_exists(user.path_join("settings.cfg")), "nothing is deleted while the game runs")
	DirAccess.remove_absolute(install.path_join(LauncherInstaller.GAME_MARK))


func from_the_command_line(install: String) -> void:
	make_install(install)
	var scene: PackedScene = load(WINDOW)
	var shown: LauncherWindow = scene.instantiate()
	shown.auto_start = false
	shown.run = LauncherRun.new(install, PLATFORM, false)
	check(not shown.run.automatic, "the fake install's launcher has \"Update automatically\" off")
	root.add_child(shown)
	await settle()
	check(not await shown.wipe_from_command_line(PackedStringArray(["--verbose"])), "no flag, no wipe")
	check(FileAccess.file_exists(install.path_join(LauncherRun.SETTINGS)), "no flag, the settings stay")
	shown.reset_game_box.button_pressed = true
	shown.list_reset()
	check("re-download" in shown.reset_game_box.text, "the second box says the game is downloaded again")
	check(shown.reset_list.text.contains(install.path_join(LauncherRun.SETTINGS)), "the confirmation names the settings' path")
	check(shown.reset_list.text.contains(install.path_join("indemma.pck")), "with the box, it names the game's packs")
	shown.reset_game_box.button_pressed = false
	shown.list_reset()
	check(not shown.reset_list.text.contains(install.path_join("indemma.pck")), "without the box, the packs are kept")
	shown.queue_free()
	await settle()


func waits_for_the_last_save(install: String, user: String, outside: String) -> void:
	make_install(install)
	make_user(user, outside)
	var marks: String = test_path("launcher-wipe-saving")
	var scene: PackedScene = load(WINDOW)
	var shown: LauncherWindow = scene.instantiate()
	shown.auto_start = false
	shown.run = LauncherRun.new(install, PLATFORM, false)
	shown.run.saving_dir = marks
	root.add_child(shown)
	await settle()
	var last: SavingBeat = SavingBeat.new(marks)
	shown.wipe_when_saved(LauncherWipe.new(install, user, false))
	check_eq(shown.run.step, LauncherRun.Step.SAVING, "a wipe waits for the last game's save")
	check("goes on" in shown.step_text(), "and the launcher says so")
	check(FileAccess.file_exists(install.path_join(LauncherRun.SETTINGS)), "nothing is deleted while it saves")
	check(not shown.run.play(), "Play does nothing meanwhile")
	last.finish()
	await await_until(func() -> bool: return not shown.run.checking, 10.0, "the wipe after the save")
	check(not FileAccess.file_exists(install.path_join(LauncherRun.SETTINGS)), "then the wipe goes through")
	check(shown.run.step != LauncherRun.Step.SAVING, "and the wait is over")
	make_install(install)
	var stuck: SavingBeat = SavingBeat.new(marks)
	shown.run.saving_most_s = 0.3
	await shown.wipe_when_saved(LauncherWipe.new(install, user, false))
	check(FileAccess.file_exists(install.path_join(LauncherRun.SETTINGS)), "a save that does not end refuses the wipe")
	check(LauncherRun.SAVING_LONG in shown.run.installer.said[-1], "and the launcher says why")
	stuck.finish()
	shown.queue_free()
	await settle()


func make_install(install: String) -> void:
	DirAccess.make_dir_recursive_absolute(install.path_join("packs"))
	var packs: Array[Dictionary] = []
	for item: Array in [["engine-" + PLATFORM, "indemma.x86_64"], ["launcher", "launcher.pck"], ["code", "indemma.pck"],
			["world", "packs/world.pck"]]:
		write(install.path_join(item[1]), "bytes of " + str(item[0]))
		packs.append({"name": item[0], "version": "1", "file": item[1], "bytes": 1, "sha256": "0"})
	packs[0]["parts"] = [{"file": "indemma.x86_64", "bytes": 1, "sha256": "0"},
		{"file": "launcher.x86_64", "bytes": 1, "sha256": "0"}]
	write(install.path_join("launcher.x86_64"), "the launcher's program")
	write(install.path_join("launcher.cfg"), "[source]\n")
	write(install.path_join(ReleaseManifest.PATH), JSON.stringify({"schema": 1, "release": "r1", "platform": PLATFORM,
		"packs": packs}))
	var settings := ConfigFile.new()
	settings.set_value("update", "automatic", false)
	settings.save(install.path_join(LauncherRun.SETTINGS))
	write(install.path_join(LauncherInstaller.PREVIOUS).path_join("indemma.pck"), "the release before")
	write(install.path_join(LauncherInstaller.WORK).path_join("indemma.pck.abc.part"), "half a download")
	write(install.path_join(LauncherInstaller.WORK).path_join(LauncherInstaller.LOCK), "0\n")


func make_user(user: String, outside: String) -> void:
	for file: String in ["renderer.cfg", "inventory_ui.cfg", "command-history.json", "profiles/idwar/profile.cfg",
			"themes/claude.tres", "shader_cache/a/b.cache", "vulkan/pipelines.cache", "logs/godot.log", ".hidden",
			"packs/manifest.json", "packs/world.pck"]:
		write(user.path_join(file), "state")
	write(outside.path_join("linked/keep.txt"), "not ours")
	write(outside.path_join("keep.cfg"), "not ours")
	write(user.get_base_dir().path_join(user.get_file() + "-beside.txt"), "beside, not ours")
	var dir: DirAccess = DirAccess.open(user)
	check_eq(dir.create_link(outside.path_join("linked"), user.path_join("link-to-folder")), OK, "a folder link made")
	check_eq(dir.create_link(outside.path_join("keep.cfg"), user.path_join("profiles/link-to-file")), OK, "a file link made")


func names(folder: String) -> PackedStringArray:
	var dir: DirAccess = DirAccess.open(folder)
	if dir == null:
		return PackedStringArray()
	dir.include_hidden = true
	var out: PackedStringArray = dir.get_directories()
	out.append_array(dir.get_files())
	out.sort()
	return out


func write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
