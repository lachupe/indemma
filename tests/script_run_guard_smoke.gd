# tier: fast
extends "res://tests/test_support.gd"

# A script run never writes the player's own rules (FIX.697, ScriptRun): tools/hud_capture.gd typed six sample rules into
# the player's real Core profile on 2026-11-29. This test names its own user folder as "the player's"
# (ScriptRun.PLAYERS_ROOT_ENV) and checks that every writer of the rules refuses it and that the rules' folders a script run
# opens are sent to a scratch folder instead. Synthetic: no map, no scene, no link.
#
#   ./run.sh --headless --script tests/script_run_guard_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func said_by(tree: ConfigTree, layer: InputProfile) -> PackedStringArray:
	var said: Array[String] = []
	var hear: Callable = func(answer: RuleSave.Answer) -> void:
		for line: String in answer.said:
			said.append(line)
	tree.saved.connect(hear)
	tree.save(layer)
	tree.saved.disconnect(hear)
	return PackedStringArray(said)

func run() -> void:
	var probe: String = "user://script-run-guard-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(probe)
	for name: String in DirAccess.get_files_at(probe):
		DirAccess.remove_absolute(probe.path_join(name))
	check(not ScriptRun.players_file(probe + "/aliases.txt"), "a test's own user folder is not the player's")
	OS.set_environment(ScriptRun.PLAYERS_ROOT_ENV, ProjectSettings.globalize_path("user://"))
	check(ScriptRun.active(), "a test is a script run")
	check(ScriptRun.players_file(probe + "/aliases.txt"), "with INDEMMA_PLAYERS_ROOT naming it, user:// is the player's")
	check(not ScriptRun.players_file(ConfigTree.TEMPLATES.path_join("core.txt")), "res:// is never the player's")
	var moved: String = ScriptRun.players("user://")
	check(not moved.begins_with("user://") and not moved.begins_with(ProjectSettings.globalize_path("user://")),
		"the rules' folder of a script run is a scratch one (%s)" % moved)
	check(ScriptRun.players("res://x") == "res://x", "a path outside user:// is left as it is")

	var core := InputProfile.new()
	core.read_text("#alias kk=kill $1\n#action >hunger You are hungry.={eat bread}")
	var said: PackedStringArray = said_by(ConfigTree.new(probe), core)
	check(said.size() == 1, "ConfigTree.save refuses the player's folder (%s)" % ", ".join(said))
	check(ConfigTree.start_character(probe, "Probe", "mage").is_empty(), "a new character's files are not written into the player's folder")
	check(ConfigTree.mirror(probe).is_empty(), "nor the mirror of the shipped files")
	FileAccess.open(probe.path_join("aliases.txt"), FileAccess.WRITE).store_string("#do x\n")
	check(RulesMigration.run(probe).is_empty(), "RulesMigration rewrites nothing in the player's folder")
	check(ProfileStore.touches_users_profiles(ProfileStore.DEFAULT_ROOT), "ProfileStore keeps nothing in the player's profiles")
	OS.unset_environment(ScriptRun.PLAYERS_ROOT_ENV)
	check_eq(Array(DirAccess.get_files_at(probe)), ["aliases.txt"], "the player's folder holds only what the test wrote itself")
	check(DirAccess.get_directories_at(probe).is_empty(), "and no folder")
	DirAccess.remove_absolute(probe.path_join("aliases.txt"))
	DirAccess.remove_absolute(probe)
	DirAccess.remove_absolute(moved.trim_suffix("/"))
	if failed:
		print("script run guard FAILED")
		end_test(1)
		return
	print("script run guard OK: %d checks" % checks_run)
	end_test(0)
