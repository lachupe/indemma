# tier: fast
extends "res://tests/test_support.gd"

# The user folder across the rename to Indemma (FEAT.441, UserDataMigration): the old folder's entries move into the
# new one once, what the new one has already stays, a second start moves nothing, and the renderer file's old
# settings section is renamed and set for the run. Synthetic: two folders in this test's own user://, no map, no scene.
# rename_repos: keep-file
#
#   ./run.sh --headless --script tests/user_data_migration_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	FileAccess.open(path, FileAccess.WRITE).store_string(text)

func remove_tree(path: String) -> void:
	for name: String in DirAccess.get_directories_at(path):
		remove_tree(path.path_join(name))
	for name: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	DirAccess.remove_absolute(path)

func check_failed_writes(base: String) -> void:
	var source: String = base.path_join("mixed")
	var destination: String = source.path_join("child")
	write(destination.path_join("stays.txt"), "untouched")
	write(source.path_join("moves.txt"), "moved")
	var issues: PackedStringArray = []
	var moved: PackedStringArray = UserDataMigration.move_over(source, destination, issues)
	check(moved == PackedStringArray(["moves.txt"]) and issues.size() == 1 and issues[0].contains(destination),
		"a directory cannot move inside itself, while the independent file moves")
	check(FileAccess.get_file_as_string(destination.path_join("stays.txt")) == "untouched"
		and FileAccess.get_file_as_string(destination.path_join("moves.txt")) == "moved",
		"both the failed and successful inputs survive")
	var old_dir: String = base.path_join("mume3d")
	var new_dir: String = base.path_join("indemma")
	var cfg: String = new_dir.path_join("renderer.cfg")
	var section: String = "case-%d" % OS.get_process_id()
	var original: String = "[mume3d]\nmode=1\nkept=2\n[%s]\nmode=3\n" % section
	write(old_dir.path_join("renderer.cfg"), original)
	DirAccess.make_dir_recursive_absolute(AtomicFile.staging_path(cfg))
	var report: String = UserDataMigration.at_start(section, cfg, new_dir)
	check(report.contains(cfg) and FileAccess.get_file_as_string(cfg) == original,
		"startup reports the failed settings replacement and preserves the exact original")
	DirAccess.remove_absolute(AtomicFile.staging_path(cfg))
	UserDataMigration.at_start(section, cfg, new_dir)
	var file := ConfigFile.new()
	check(file.load(cfg) == OK and not file.has_section("mume3d") and file.get_value(section, "mode") == 3
		and file.get_value(section, "kept") == 2, "retry keeps the new values and recovers missing settings")
	for key: String in ["mode", "kept"]:
		ProjectSettings.set_setting(section + "/" + key, null)

func run() -> void:
	var root: String = ProjectSettings.globalize_path("user://").path_join("user-data-migration-%d" % OS.get_process_id())
	var old_dir: String = root.path_join("mume3d")
	var new_dir: String = root.path_join("indemma")
	check_eq(UserDataMigration.old_folder(new_dir), old_dir, "a release's folder had the old name beside it")
	check_eq(UserDataMigration.old_folder(root.path_join("Indemma")), root.path_join("MUME · Room Playground"),
		"a checkout's app_userdata folder had the old project name")
	check_eq(UserDataMigration.old_folder(old_dir), "", "the old name itself has no older one: nothing moves before the rename")
	check(UserDataMigration.move_over("", new_dir).is_empty(), "no old folder: nothing moves")

	write(old_dir.path_join("renderer.cfg"), "[mume3d]\n\nauto_max_fps=true\nprops=\"far\"\n\n[rendering]\n\nx=1\n")
	write(old_dir.path_join("profiles/Idwar/aliases.txt"), "#alias kk=kill $1\n")
	write(old_dir.path_join(Settings.USER_FILE.get_file()), "{\"key_preset\": \"mume3d\"}")
	write(old_dir.path_join("logs/old.log"), "old\n")
	write(new_dir.path_join("logs/new.log"), "the engine's log of this start\n")
	var moved: PackedStringArray = UserDataMigration.move_over(old_dir, new_dir)
	moved.sort()
	check_eq(Array(moved), [Settings.USER_FILE.get_file(), "profiles", "renderer.cfg"], "every entry the new folder lacks moves over")
	check(FileAccess.file_exists(new_dir.path_join("profiles/Idwar/aliases.txt")), "a profile's rules moved whole")
	check(FileAccess.file_exists(old_dir.path_join("logs/old.log")), "what the new folder had already stays in the old one")
	check(FileAccess.file_exists(new_dir.path_join("logs/new.log")), "the new folder's own entry is kept")
	check(FileAccess.file_exists(old_dir.path_join(UserDataMigration.NOTE)), "the old folder says where its files went")
	check(UserDataMigration.move_over(old_dir, new_dir).is_empty(), "a second start moves nothing")

	var cfg: String = new_dir.path_join("renderer.cfg")
	check(UserDataMigration.rename_section(cfg, "mume3d", "indemma"), "the old settings section is renamed")
	var file := ConfigFile.new()
	file.load(cfg)
	check(not file.has_section("mume3d") and file.get_value("indemma", "props", "") == "far",
		"its values are under the new section")
	check_eq(file.get_value("rendering", "x", 0), 1, "the engine's own sections are kept")
	check(not UserDataMigration.rename_section(cfg, "mume3d", "indemma"), "a second start renames nothing")
	check(not UserDataMigration.rename_section(cfg, "mume3d", "mume3d"), "before the rename the names are one: nothing")
	var setting: String = "indemma-migration-test-%d" % OS.get_process_id()
	file.set_value(setting, "k", 3)
	file.save(cfg)
	check_eq(UserDataMigration.load_section(cfg, setting), 1, "the moved section's values are set for this run")
	check_eq(ProjectSettings.get_setting(setting + "/k", 0), 3, "as the engine would have read them at the start")
	ProjectSettings.set_setting(setting + "/k", null)

	var line: String = UserDataMigration.at_start("indemma", cfg, root.path_join("elsewhere"))
	check_eq(line, "", "a folder with no old name: at_start does nothing")
	check_failed_writes(root.path_join("failures"))
	remove_tree(root)
	if failed:
		print("user data migration FAILED")
		end_test(1)
		return
	print("user data migration OK: %d checks" % checks_run)
	end_test(0)
