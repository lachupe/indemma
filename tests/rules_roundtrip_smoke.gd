# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")

const IMPORTED: PackedStringArray = [
	"#include extra",
	"#alias mylook=look",
	"#bind F8=mylook",
	"#list pace=slow,fast",
	"#button -icon flee Run={flee}",
	"#button Rest={rest}",
	"#action >glued ^The door is closed.={say glued}",
]

var ROOT: String = "user://rules_roundtrip_smoke-%d" % OS.get_process_id()
var app: Node3D
var link: OfflineLink
var commands: CommandRunner
var engine: CommandEngine
var seconds: float = 100.0

func _initialize() -> void:
	call_deferred("run")

func state(game: String) -> void:
	link.driving = true
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": game, "echo": true}]])

func play() -> void:
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	current_scene = app
	await settle(4)
	commands = app.commands
	engine = commands.engine
	engine.clock = func() -> float: return seconds
	await connect_and_play()

func connect_and_play() -> void:
	link.attached = true
	link.set_state("connected")
	state("playing")
	link.feed([[Protocol.CHAR_NAME, {"name": "Tester"}]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "position": "standing"}]])
	await settle(3)
	check(engine.listening.call(), "playing and driving, rules run")

func typed(line: String) -> void:
	seconds += 20.0
	link.sent.clear()
	commands.run_typed(line)

func write_rules(file: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ConfigTree.folder(ROOT))
	AtomicFile.write_text(ConfigTree.folder(ROOT).path_join(file), text)

func read_rules(file: String) -> String:
	return FileAccess.get_file_as_string(ConfigTree.folder(ROOT).path_join(file))

func saved() -> void:
	await await_until(func() -> bool: return not engine.tree.saving(), 5.0, "the rules saved")
	await settle()

func round_trip() -> void:
	app.profiles = Store.new(ROOT.path_join("profiles"), true)
	app.profiles_controller.apply_profile(app.profiles.create({"name": "Tester", "side": "free", "race": "man", "class": "mage"}))
	await settle()
	DirAccess.make_dir_recursive_absolute(ConfigTree.own_include_path(ROOT, "extra").get_base_dir())
	AtomicFile.write_text(ConfigTree.own_include_path(ROOT, "extra"), "#alias fromextra=look\n")
	write_rules("import.txt", "\n".join(IMPORTED) + "\n")
	typed("#import -char import.txt")
	typed("#export first.txt")
	var first: PackedStringArray = read_rules("first.txt").split("\n")
	for line: String in IMPORTED:
		check(first.has(line), "#export holds what #import read: %s" % line)
	await saved()
	typed("#reload")
	await saved()
	typed("#export second.txt")
	check_eq(read_rules("second.txt"), read_rules("first.txt"), "and the same text again after the rules are read again")

func file_origins() -> void:
	var folder: String = ConfigTree.folder(ROOT)
	var beside: String = ROOT.path_join("config-other")
	var outside: String = beside.path_join("outside.txt")
	var original: String = "#alias external=say outside\n"
	DirAccess.make_dir_recursive_absolute(beside)
	AtomicFile.write_text(outside, original)
	var absolute: String = ProjectSettings.globalize_path(outside)
	for path: String in [outside, absolute, "../config-other/outside.txt", "..\\config-other\\outside.txt"]:
		engine.run_rule("action", "#import -char " + path, {})
		engine.run_rule("action", "#export " + path, {})
		check(not engine.has_alias("external") and FileAccess.get_file_as_string(outside) == original,
			"a rule cannot read or overwrite a file beside config via %s" % path)
	typed("#alias indirect=#export " + outside)
	typed("indirect")
	check(engine.has_alias("indirect") and FileAccess.get_file_as_string(outside) == original, "a typed alias still runs as a rule")
	var inside: String = folder.path_join("shared")
	DirAccess.make_dir_recursive_absolute(inside)
	AtomicFile.write_text(inside.path_join("rules.txt"), "#alias nested=say inside\n")
	engine.run_rule("action", "#import shared/rules.txt", {})
	engine.run_rule("action", "#export shared/copy.txt", {})
	check(engine.has_alias("nested") and read_rules("shared/copy.txt").contains("nested=say inside"),
		"a rule can still import and export inside a config subfolder")
	if OS.get_name() == "Linux":
		var dir := DirAccess.open(ProjectSettings.globalize_path(folder))
		var linked: String = ProjectSettings.globalize_path(folder.path_join("linked"))
		var pending: String = ProjectSettings.globalize_path(AtomicFile.staging_path(folder.path_join("safe.txt")))
		check(dir.create_link(absolute.get_base_dir(), linked) == OK and dir.create_link(absolute, pending) == OK,
			"the fixture links both a subfolder and an export stage")
		engine.run_rule("action", "#import linked/outside.txt", {})
		engine.run_rule("action", "#export linked/outside.txt", {})
		engine.run_rule("action", "#export safe.txt", {})
		check(not engine.has_alias("external") and FileAccess.get_file_as_string(outside) == original
			and not FileAccess.file_exists(folder.path_join("safe.txt")), "rules refuse linked folders and staging files")
		DirAccess.remove_absolute(linked)
		DirAccess.remove_absolute(pending)
	typed("#import -char " + outside)
	typed("#export " + absolute)
	check(engine.has_alias("external") and FileAccess.get_file_as_string(outside).contains("nested=say inside"),
		"an explicit typed command may select a file outside config")
	await saved()

func echo_like_line() -> void:
	typed("#action >echo ^open door=say heard it")
	typed("open door")
	link.sent.clear()
	engine.hear_output("open door\n")
	check(link.sent == ["say heard it"], "a line equal to a command just sent reaches the actions: %s" % [link.sent])

func half_line() -> void:
	link.sent.clear()
	engine.hear_output("The door is clo")
	engine.hear_output("sed.\n")
	check(link.sent == ["say glued"], "a half line is finished by the next chunk: %s" % [link.sent])
	link.sent.clear()
	engine.hear_output("The door is clo")
	link.close()
	await connect_and_play()
	link.sent.clear()
	engine.hear_output("sed.\n")
	check(link.sent.is_empty(), "a half line does not outlive the link: %s" % [link.sent])
	engine.hear_output("The door is closed.\n")
	check(link.sent == ["say glued"], "and the first whole line after it is heard as it is: %s" % [link.sent])
	engine.hear_output("The door is clo")
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "disconnected", "game": "playing", "echo": true}]])
	state("playing")
	link.feed([[Protocol.CHAR_NAME, {"name": "Tester"}]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "position": "standing"}]])
	await settle(3)
	check(engine.listening.call(), "playing again, rules run")
	link.sent.clear()
	engine.hear_output("sed.\n")
	check(link.sent.is_empty(), "a half line does not outlive MUME's side of the session: %s" % [link.sent])
	engine.hear_output("The door is closed.\n")
	check(link.sent == ["say glued"], "and a whole line after it is heard: %s" % [link.sent])

func capped() -> void:
	seconds += 20.0
	link.sent.clear()
	engine.run_rule("action probe", ";".join(range(40).map(func(_n: int) -> String: return "look")), {})
	check(not link.sent.is_empty() and link.sent.size() <= SendCap.A_SECOND, "a rule's sends are capped: %d" % link.sent.size())

func run() -> void:
	await play()
	await round_trip()
	await file_origins()
	echo_like_line()
	await half_line()
	capped()
	app.queue_free()
	await process_frame
	end_test()
